# CBC Insight

CBC Insight is a mobile application designed to help users understand Complete Blood Count (CBC) laboratory reports through OCR-based data extraction, CBC result interpretation, and machine-learning-based anomaly detection.

The application extracts CBC measurements from laboratory reports, allows users to review and confirm the extracted information, and presents understandable interpretations of their results.

## Key Features

- **CBC Report Upload** – Upload CBC laboratory reports in supported image or PDF formats.
- **OCR-Based Data Extraction** – Extract CBC measurements from supported report images using PaddleOCR and Tesseract OCR.
- **Measurement Review** – Review and correct extracted CBC values and reference ranges before analysis.
- **CBC Result Interpretation** – Identify measurements as LOW, HIGH, or NORMAL based on the reference ranges provided by the laboratory.
- **Machine-Learning-Based Anomaly Detection** – Use an Isolation Forest model to assess CBC measurement patterns.
- **Educational Information** – Provide explanations to help users understand CBC measurements and their purpose.

## Technologies Used

| Component | Technologies |
|---|---|
| Mobile Application | Flutter, Dart |
| Backend API | Python, FastAPI |
| OCR | PaddleOCR, Tesseract OCR |
| Image Processing | OpenCV, Pillow |
| Machine Learning | Scikit-learn, Isolation Forest |
| Data Processing | Pandas, NumPy |
| Model Serialization | Joblib |
| Database | SQLite |

## Project Structure

```text
CBC_Insight/
|
|-- backend/
|   |-- main.py
|   |-- requirements.txt
|   |-- cbc_model_bundle.pkl
|   |-- cbc_insight.db       (created locally at runtime)
|   |-- uploads/             (created locally at runtime)
|
|-- mobile/
|   |-- lib/
|   |-- android/
|   |-- ios/
|   |-- pubspec.yaml
|
|-- README.md
```

## Backend Setup

### Prerequisites

- Python 3.10
- Git
- Tesseract OCR
- PaddlePaddle
- Internet connection for installing dependencies and downloading OCR model files when needed

### 1. Clone the Repository

```bash
git clone https://github.com/gwyneth2007/CBC_Insight.git
cd CBC_Insight
```

### 2. Create a Virtual Environment

```bash
python -m venv .venv
```

Activate the environment.

**Git Bash:**

```bash
source .venv/Scripts/activate
```

**Windows PowerShell:**

```powershell
.\.venv\Scripts\Activate.ps1
```

### 3. Install Backend Dependencies

Navigate to the backend directory:

```bash
cd backend
```

Install the Python dependencies:

```bash
python -m pip install -r requirements.txt
```

Install the CPU version of PaddlePaddle separately:

```bash
python -m pip install paddlepaddle==3.2.0 -i https://www.paddlepaddle.org.cn/packages/stable/cpu/
```

### 4. Install Tesseract OCR

Tesseract OCR must be installed separately from the Python packages.

For Windows, the executable is commonly installed at:

```text
C:\Program Files\Tesseract-OCR\tesseract.exe
```

Make sure Tesseract is accessible through your system PATH or configured for `pytesseract`.

### 5. Run the Backend Server

From the `backend` directory, run:

```bash
uvicorn main:app --host 0.0.0.0 --port 8000
```

The API will be available at:

```text
http://127.0.0.1:8000
```

### 6. Verify the Backend

Open the health endpoint:

```text
http://127.0.0.1:8000/health
```

The backend should report that the model is loaded and that it has 20 features.

Interactive API documentation is available at:

```text
http://127.0.0.1:8000/docs
```

## Flutter Mobile Application Setup

### Prerequisites

- Flutter SDK
- Dart SDK
- Android Studio
- Android SDK
- Android emulator or Android device

### 1. Navigate to the Mobile Directory

From the project root:

```bash
cd mobile
```

### 2. Install Flutter Dependencies

```bash
flutter pub get
```

### 3. Check Connected Devices

```bash
flutter devices
```

### 4. Run the Application

For the default connected device:

```bash
flutter run
```

To specify a device:

```bash
flutter run -d DEVICE_ID
```

Replace `DEVICE_ID` with the identifier displayed by `flutter devices`.

## Connecting the Mobile Application to the Backend

The backend server must be running before using the mobile application's API-dependent features.

### Android Emulator

Use the following base URL when running the app on an Android emulator:

```text
http://10.0.2.2:8000
```

The address `10.0.2.2` allows the Android emulator to access the host computer's localhost.

### Physical Android Device

When using a physical Android device:

1. Connect the computer and phone to the same Wi-Fi network.
2. Find the computer's local IPv4 address using `ipconfig` on Windows.
3. Configure the mobile application's API base URL using that address.

Example:

```text
http://192.168.x.x:8000
```

Replace the example IP address with the computer's actual IPv4 address.

The backend must be started with `--host 0.0.0.0` so that other devices on the local network can access it. Windows Firewall may also need to allow the connection.

## Backend API Endpoints

The FastAPI backend provides the following endpoints:

| Method | Endpoint | Description |
|---|---|---|
| GET | `/` | Returns the API welcome message and running status. |
| GET | `/health` | Checks backend health and machine-learning model availability. |
| POST | `/predict` | Performs Isolation Forest anomaly prediction. |
| POST | `/interpret` | Interprets CBC measurements using their reference ranges. |
| POST | `/upload-report` | Accepts and validates CBC report uploads in JPG, PNG, and PDF formats. |
| POST | `/extract-text` | Extracts and processes CBC report text from JPG and PNG images. |
| POST | `/review-report` | Receives reviewed CBC measurements and reference ranges and saves confirmed reviews. |
| POST | `/analyze` | Analyzes a saved CBC review and returns available CBC interpretations and anomaly assessment. |

### API Workflow

The main report-processing workflow is:

1. Upload a CBC report.
2. Extract CBC measurements from the supported report image.
3. Review and correct the extracted measurements and reference ranges.
4. Submit the reviewed information for confirmation.
5. Analyze the confirmed CBC report.
6. View the CBC interpretations and, when the required measurements are available, the machine-learning anomaly assessment.

## Machine Learning Model

CBC Insight uses an **Isolation Forest** model for unsupervised anomaly detection.

The model assesses patterns across 20 CBC features:

```text
WBC, LY%, MO%, NE%, EO%, BA%,
LY#, MO#, NE#, EO#, BA#,
RBC, HGB, HCT, MCV, MCHC, MCH, RDW, PLT, MPV
```

The model was configured using the following parameters:

| Parameter | Value |
|---|---|
| Algorithm | Isolation Forest |
| Number of Estimators | 300 |
| Contamination | 0.05 |
| Random State | 42 |

The trained model and its required feature information are stored in:

```text
backend/cbc_model_bundle.pkl
```

### Understanding the Results

CBC Insight provides two different types of assessment:

**1. CBC Reference-Range Interpretation**

Each measurement is compared with the reference range supplied by the laboratory. The result can be classified as:

- LOW
- NORMAL
- HIGH

**2. Machine-Learning Anomaly Assessment**

The Isolation Forest model evaluates the overall pattern of the available CBC measurements.

- `1` – Not flagged as anomalous.
- `-1` – Flagged as anomalous.

These assessments serve different purposes. A measurement can be within its reference range while the overall pattern is flagged as anomalous, or vice versa.

**Important:** The machine-learning model requires all 20 features to perform its anomaly assessment. If some required measurements are missing from a report, CBC reference-range interpretations may still be provided, but the model-based anomaly assessment will not be available.

An anomaly flag is not a medical diagnosis. Likewise, a result that is not flagged as anomalous does not establish that a person is healthy.

## Database and File Storage

CBC Insight uses SQLite for persistent storage of confirmed CBC reviews.

The database is created locally in the backend directory:

```text
backend/cbc_insight.db
```

Uploaded report files are stored locally in:

```text
backend/uploads/
```

These files and the database are generated during application use and are not required to be included in the source repository.

## Important Notes

- The trained model bundle `cbc_model_bundle.pkl` must be available in the backend directory for model-based analysis.
- PaddleOCR may initialize or download its OCR model files during its first use.
- The `/upload-report` endpoint accepts JPG, PNG, and PDF files. However, the current `/extract-text` endpoint processes JPG and PNG images only.
- Extracted measurements and reference ranges should be reviewed and confirmed before analysis.
- The availability of machine-learning anomaly assessment depends on whether all 20 required CBC features are present.
- Do not commit patient reports, personal medical information, local database files, or other sensitive data to the repository.

## Disclaimer

CBC Insight is an academic project and is intended for educational and informational purposes only.

The application does not replace professional medical advice, diagnosis, or treatment. Its interpretations and machine-learning assessments should not be used as the sole basis for medical decisions. Users should consult qualified healthcare professionals for the interpretation of laboratory results and any health-related concerns.