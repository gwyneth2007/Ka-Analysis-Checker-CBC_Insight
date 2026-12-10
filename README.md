# CBC Insight

CBC Insight is a mobile application designed to help users understand Complete Blood Count (CBC) laboratory reports through OCR-based data extraction, CBC result interpretation, and machine-learning-based anomaly detection.

The application consists of:

- **Flutter:** Mobile application interface.
- **FastAPI:** Backend API.
- **PaddleOCR:** Text extraction from CBC reports.
- **Tesseract OCR:** Additional OCR support.
- **Isolation Forest:** Unsupervised machine learning for identifying unusual CBC patterns.

> **Disclaimer:** CBC Insight is an academic prototype and is not a substitute for professional medical advice, diagnosis, or treatment. Its anomaly detection results are not medical diagnoses.

---

## 1. Project Structure

```text
CBC_Insight/
|-- backend/
|   |-- main.py
|   |-- requirements.txt
|   `-- cbc_model_bundle.pkl
|-- mobile/
|   |-- lib/
|   `-- pubspec.yaml
`-- README.md
```

The database and uploaded reports are generated locally when the application is used.

---

## 2. Backend Setup

### Prerequisites

Install:
- Python 3.10
- Git
- Tesseract OCR
- Flutter SDK (for the mobile application)

### Step 1: Open the project directory

Open a terminal in the project root:

```bash
cd CBC_Insight
```

### Step 2: Create a Python virtual environment

```bash
python -m venv .venv
```

Activate it in Git Bash:

```bash
source .venv/Scripts/activate
```

### Step 3: Install backend dependencies

Navigate to the backend directory:

```bash
cd backend
```

Install the packages:

```bash
python -m pip install -r requirements.txt
```

### Step 4: Install PaddlePaddle

PaddlePaddle is installed separately using its CPU package index:

```bash
python -m pip install paddlepaddle==3.2.0 -i https://www.paddlepaddle.org.cn/packages/stable/cpu/
```

### Step 5: Install Tesseract OCR

Install Tesseract OCR separately because it is a system application, not a Python package.

Example Windows installation path:

```text
C:\Program Files\Tesseract-OCR\tesseract.exe
```

Configure its executable path in the backend if it is not automatically detected.

### Step 6: Start the backend server

From the `backend` directory:

```bash
uvicorn main:app --host 0.0.0.0 --port 8000
```

Keep this terminal open while using the mobile application.

### Step 7: Verify the backend

Open this address in a browser:

```text
http://127.0.0.1:8000/health
```

Expected response:

```json
{
  "status": "healthy",
  "model_loaded": true,
  "feature_count": 20
}
```

API documentation:

```text
http://127.0.0.1:8000/docs
```

---

## 3. Flutter Mobile Application Setup

### Prerequisites

Install:
- Flutter SDK
- Android Studio
- Android SDK
- An Android emulator or physical Android device

### Step 1: Navigate to the mobile directory

Open another terminal from the project root:

```bash
cd mobile
```

### Step 2: Install Flutter dependencies

```bash
flutter pub get
```

### Step 3: Check connected devices

```bash
flutter devices
```

### Step 4: Run the application

For an Android emulator:

```bash
flutter run
```

For a connected physical Android device:

```bash
flutter run -d DEVICE_ID
```

Replace `DEVICE_ID` with the identifier displayed by `flutter devices`.

---

## 4. Connecting the Mobile App to the Backend

The backend and mobile application must be able to communicate over the network.

### Android Emulator

Use:

```text
http://10.0.2.2:8000
```

### Physical Android Device

1. Connect the phone and computer to the same Wi-Fi network.
2. Find the computer's IPv4 address using:

   ```bash
   ipconfig
   ```

3. Locate the active Wi-Fi adapter's IPv4 address.
4. Configure the mobile application's backend URL using that address.

Example:

```text
http://192.168.x.x:8000
```

Replace the example address with the computer's actual current IPv4 address.

Make sure the backend is running with `--host 0.0.0.0` and that Windows Firewall allows the connection.

---

## 5. Main Backend API Endpoints

| Endpoint | Purpose |
|---|---|
| `/` | Backend welcome endpoint |
| `/health` | Checks backend and model status |
| `/predict` | Performs model prediction |
| `/interpret` | Interprets CBC measurements |
| `/upload-report` | Uploads a CBC report |
| `/extract-text` | Extracts text from a report |
| `/review-report` | Reviews extracted CBC measurements |
| `/analyze` | Performs CBC analysis |

Interactive API testing is available through `/docs`.

---

## 6. Machine Learning Model

CBC Insight uses an Isolation Forest model for unsupervised anomaly detection.

Model configuration:

- Algorithm: Isolation Forest
- Number of input features: 20
- Estimators: 300
- Contamination: 0.05
- Random state: 42

The model identifies CBC measurement patterns that may be statistically unusual.

- **Not Flagged (1):** No unusual statistical pattern was detected.
- **Flagged (-1):** An unusual statistical pattern was detected.

These predictions are separate from the Low, Normal, and High interpretations based on laboratory reference ranges.

An anomaly does not necessarily indicate a disease, and the absence of an anomaly does not guarantee that a person is healthy.

---

## 7. Important Notes

- The backend must be running before the mobile application can communicate with it.
- The `cbc_model_bundle.pkl` file is required for machine-learning predictions.
- The first PaddleOCR initialization may download OCR model files.
- The SQLite database and uploaded reports are generated during application use.
- Do not upload personal patient reports, database files, credentials, or other sensitive information to a public repository.
- Keep Python dependencies and environment-specific configuration consistent when setting up the project on another computer.

---

## 8. Technologies Used

- Flutter
- Dart
- Python
- FastAPI
- PaddleOCR
- Tesseract OCR
- OpenCV
- Pandas
- NumPy
- Scikit-learn
- Isolation Forest
- SQLite