# AI Chat Local

تطبيق سطح مكتب Flutter وخدمة FastAPI لتشغيل نموذج Qwen3-14B محليًا. Flutter واجهة فقط؛ الأوزان والتوليد يعملان في Python.

## التشغيل

```bash
cd backend
python3 -m venv .venv
. .venv/bin/activate
pip install -r requirements.txt
MODEL_PATH=/home/axe/AI/Qwen3-14B uvicorn app:app --host 127.0.0.1 --port 8000
```

في نافذة ثانية:

```bash
cd flutter_app
flutter pub get
flutter run -d linux
```

افتح التطبيق، اضغط **Start Model**، ثم افتح المحادثة. تُحفظ المحادثات والإعدادات في `backend/data/chat.db`.

## API

`GET /status`, `POST /start`, `POST /generate` (SSE), `POST /stop`, `POST /settings`, `GET /settings`, `GET /model`, `GET /metrics`, `GET /conversations`, `POST /conversation`, و`DELETE /conversation/{id}`.

يمكن تغيير عنوان الخادم في `LocalApi` إذا شُغّل الخادم على جهاز آخر. تدعم طبقة Python أي نموذج Hugging Face يوفّر chat template، مما يمهّد لإضافة Llama أو Mistral أو DeepSeek.
