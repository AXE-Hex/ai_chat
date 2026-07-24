"""Local Hugging Face model lifecycle and token streaming."""
import threading
import time
from pathlib import Path
from typing import Any, Iterator

import torch
from transformers import AutoModelForCausalLM, AutoTokenizer, StoppingCriteria, StoppingCriteriaList, TextIteratorStreamer


class StopGeneration(StoppingCriteria):
    def __init__(self, stop_event: threading.Event) -> None:
        self.stop_event = stop_event

    def __call__(self, input_ids: torch.LongTensor, scores: torch.FloatTensor, **_: Any) -> bool:
        return self.stop_event.is_set()


class LocalModel:
    """Owns one model instance; the UI never loads model weights."""
    def __init__(self, model_path: str) -> None:
        self.model_path = Path(model_path)
        self.model: Any = None
        self.tokenizer: Any = None
        self.device = "cuda" if torch.cuda.is_available() else "cpu"
        self.loaded_at: float | None = None
        self.load_seconds = 0.0
        self.stop_event = threading.Event()
        self.generating = False
        self.tokens_per_second = 0.0
        self._lock = threading.Lock()

    @property
    def loaded(self) -> bool:
        return self.model is not None

    def load(self) -> None:
        if self.loaded:
            return
        if not self.model_path.exists():
            raise FileNotFoundError(f"Model directory does not exist: {self.model_path}")
        started = time.perf_counter()
        dtype = torch.float16 if self.device == "cuda" else torch.float32
        self.tokenizer = AutoTokenizer.from_pretrained(self.model_path, trust_remote_code=True)
        self.model = AutoModelForCausalLM.from_pretrained(
            self.model_path, torch_dtype=dtype, device_map="auto" if self.device == "cuda" else None,
            low_cpu_mem_usage=True, trust_remote_code=True,
        )
        if self.device == "cpu":
            self.model.to(self.device)
        self.model.eval()
        self.loaded_at = time.time()
        self.load_seconds = time.perf_counter() - started

    def unload(self) -> None:
        self.stop()
        self.model, self.tokenizer, self.loaded_at = None, None, None
        if torch.cuda.is_available():
            torch.cuda.empty_cache()

    def stop(self) -> None:
        self.stop_event.set()

    def generate(self, messages: list[dict[str, str]], settings: dict[str, Any]) -> Iterator[str]:
        if not self.loaded:
            raise RuntimeError("Model is not loaded")
        with self._lock:
            self.stop_event.clear()
            self.generating = True
            try:
                prompt = self.tokenizer.apply_chat_template(messages, tokenize=False, add_generation_prompt=True)
                inputs = self.tokenizer([prompt], return_tensors="pt").to(self.model.device)
                streamer = TextIteratorStreamer(self.tokenizer, skip_prompt=True, skip_special_tokens=True)
                options = dict(
                    **inputs, streamer=streamer, do_sample=settings["temperature"] > 0,
                    temperature=settings["temperature"], top_p=settings["top_p"], top_k=settings["top_k"],
                    max_new_tokens=settings["max_tokens"], repetition_penalty=settings["repetition_penalty"],
                    stopping_criteria=StoppingCriteriaList([StopGeneration(self.stop_event)]),
                )
                worker = threading.Thread(target=self.model.generate, kwargs=options, daemon=True)
                started, count = time.perf_counter(), 0
                worker.start()
                for piece in streamer:
                    count += len(self.tokenizer.encode(piece, add_special_tokens=False))
                    elapsed = max(time.perf_counter() - started, 0.001)
                    self.tokens_per_second = count / elapsed
                    yield piece
            finally:
                self.generating = False

    def information(self) -> dict[str, Any]:
        config = self.model.config if self.loaded else None
        size = sum(p.numel() for p in self.model.parameters()) if self.loaded else 0
        return {"name": self.model_path.name, "loaded": self.loaded, "device": self.device,
                "layers": getattr(config, "num_hidden_layers", None), "hidden_size": getattr(config, "hidden_size", None),
                "parameters": size, "load_seconds": self.load_seconds, "tokens_per_second": self.tokens_per_second}
