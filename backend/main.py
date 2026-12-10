
from pathlib import Path
from turtle import width

import joblib
import pandas as pd
import math
import shutil
import uuid
import pytesseract
import os
import cv2
import numpy as np
import re
import sqlite3
import json
import difflib
import time
import traceback

from PIL import Image, ImageOps
from fastapi import FastAPI, HTTPException
from pydantic import BaseModel, Field
from fastapi import UploadFile, File
from pytesseract import Output
from paddleocr import PaddleOCR

# Configure Tesseract OCR for Windows and Linux.
if os.name == "nt":
    pytesseract.pytesseract.tesseract_cmd = (
        r"C:\Program Files\Tesseract-OCR\tesseract.exe"
    )
else:
    pytesseract.pytesseract.tesseract_cmd = "/usr/bin/tesseract"


# Initialize PaddleOCR once when the backend starts
try:
    paddle_ocr = PaddleOCR(
        text_detection_model_name="PP-OCRv5_mobile_det",
        text_recognition_model_name="en_PP-OCRv5_mobile_rec",
        use_doc_orientation_classify=False,
        use_doc_unwarping=False,
        use_textline_orientation=False,
        device="cpu"
    )

    print("PaddleOCR PP-OCRv5 Mobile initialized successfully.")

except Exception as e:
    paddle_ocr = None
    print(f"PaddleOCR initialization failed: {e}")

    

def extract_paddle_text(image_array):
    if paddle_ocr is None:
        return ""

    try:
        results = paddle_ocr.predict(input=image_array)
        extracted_lines = []

        for result in results:
            result_data = result.json
            print("\n--- PADDLEOCR STRUCTURE ---")
            print(result_data)

            if isinstance(result_data, dict):
                result_data = result_data.get("res", result_data)

                # TEMPORARY: inspect PaddleOCR text and positions
                print("\n--- PADDLEOCR STRUCTURE ---")
                print("Available fields:", result_data.keys())
                print("Recognized text:", result_data.get("rec_texts", [])[:5])
                print("Text positions:", result_data.get("dt_polys", [])[:5])

                recognized_text = result_data.get("rec_texts", [])

                for line in recognized_text:
                    if line and str(line).strip():
                        extracted_lines.append(str(line).strip())

        return "\n".join(extracted_lines)

    except Exception as e:
        print(f"PaddleOCR extraction error: {e}")
        return ""
    
def extract_paddle_layout(image_array):
    if paddle_ocr is None:
        return []

    try:
        results = paddle_ocr.predict(input=image_array)
        items = []

        for result in results:
            data = result.json

            if isinstance(data, dict):
                data = data.get("res", data)

            texts = data.get("rec_texts", [])
            boxes = data.get("rec_boxes", [])
            scores = data.get("rec_scores", [])

            for text, box, score in zip(texts, boxes, scores):
                x1, y1, x2, y2 = box

                items.append({
                    "text": str(text).strip(),
                    "x": (x1 + x2) / 2,
                    "y": (y1 + y2) / 2,
                    "confidence": float(score)
                })

        items.sort(key=lambda item: (item["y"], item["x"]))

        return items

    except Exception as e:
        print(f"PaddleOCR layout extraction error: {e}")
        return []


# Locate and load the trained model
BASE_DIR = Path(__file__).resolve().parent
MODEL_PATH = BASE_DIR / "cbc_model_bundle.pkl"

UPLOAD_DIR = BASE_DIR / "uploads"
UPLOAD_DIR.mkdir(exist_ok=True)
MAX_UPLOAD_SIZE = 10 * 1024 * 1024  # 10 MB


def validate_file_content(file_path, content_type):

    try:
        if content_type in {"image/jpeg", "image/png"}:

            with Image.open(file_path) as image:
                image.verify()

                if content_type == "image/jpeg" and image.format != "JPEG":
                    return False

                if content_type == "image/png" and image.format != "PNG":
                    return False

        elif content_type == "application/pdf":

            with open(file_path, "rb") as file:
                signature = file.read(5)

            if signature != b"%PDF-":
                return False

        return True

    except Exception:
        return False


REQUIRED_CBC_FEATURES = [
    "WBC", "LY%", "MO%", "NE%", "EO%", "BA%",
    "LY#", "MO#", "NE#", "EO#", "BA#",
    "RBC", "HGB", "HCT", "MCV", "MCHC",
    "MCH", "RDW", "PLT", "MPV"
]  

DB_PATH = BASE_DIR / "cbc_insight.db"


def init_db():
    with sqlite3.connect(DB_PATH) as connection:
        connection.execute("""
            CREATE TABLE IF NOT EXISTS reviews (
                review_id TEXT PRIMARY KEY,
                values_json TEXT NOT NULL,
                ranges_json TEXT NOT NULL
            )
        """)


init_db()

if not MODEL_PATH.exists():
    raise FileNotFoundError(f"Model file not found: {MODEL_PATH}")

model_bundle = joblib.load(MODEL_PATH)

model = model_bundle["model"]
FEATURES = model_bundle["features"]

# Create FastAPI application
app = FastAPI(
    title="CBC Insight API",
    description="Machine learning-powered CBC pattern assessment",
    version="1.0.0"
)


class CBCRequest(BaseModel):
    values: dict[str, float] = Field(
        ...,
        description="CBC measurements using the original feature names"
    )

class CBCReviewRange(BaseModel):
    low: float
    high: float


class CBCReviewRequest(BaseModel):
    values: dict[str, float]
    reference_ranges: dict[str, CBCReviewRange]
    review_confirmed: bool

class CBCAnalysisRequest(BaseModel):
    review_id: str

@app.get("/")
def home():
    return {
        "message": "Welcome to CBC Insight API",
        "status": "running"
    }


@app.get("/health")
def health_check():
    return {
        "status": "healthy",
        "model_loaded": True,
        "feature_count": len(FEATURES)
    }


@app.post("/predict")
def predict_cbc(request: CBCRequest):

    values = request.values

    # Check for missing and unexpected features
    missing = [f for f in FEATURES if f not in values]
    unexpected = [f for f in values if f not in FEATURES]

    if missing or unexpected:
        raise HTTPException(
            status_code=422,
            detail={
                "missing_features": missing,
                "unexpected_features": unexpected
            }
        )

    # Arrange values in the original training order
    input_data = pd.DataFrame(
        [[values[f] for f in FEATURES]],
        columns=FEATURES
    )

    # Generate anomaly prediction
    prediction = int(model.predict(input_data)[0])
    anomaly_score = float(model.decision_function(input_data)[0])

    result = (
        "ANOMALOUS"
        if prediction == -1
        else "NOT_FLAGGED_AS_ANOMALOUS"
    )

    return {
        "result": result,
        "prediction": prediction,
        "anomaly_score": anomaly_score,
        "message": (
            "The CBC pattern was flagged as unusual by the model."
            if prediction == -1
            else "The CBC pattern was not flagged as unusual by the model."
        ),
        "warning": (
            "This is an anomaly detection result, not a medical diagnosis."
        )
    }


class ReferenceRange(BaseModel):
    low: float
    high: float


class CBCInterpretationRequest(BaseModel):
    values: dict[str, float]
    reference_ranges: dict[str, ReferenceRange]


@app.post("/interpret")
def interpret_cbc(request: CBCInterpretationRequest):
    values = request.values
    ranges = request.reference_ranges

    unexpected = [name for name in values if name not in FEATURES]
    if unexpected:
        raise HTTPException(
            status_code=422,
            detail={"unexpected_features": unexpected}
        )

    results = {}

    for feature, value in values.items():
        if not math.isfinite(value):
            raise HTTPException(
                status_code=422,
                detail=f"{feature} must be a finite number."
            )

        if feature not in ranges:
            results[feature] = {
                "status": "REFERENCE_RANGE_UNAVAILABLE",
                "value": value,
                "message": "No reference range was provided."
            }
            continue

        reference = ranges[feature]
        low = reference.low
        high = reference.high

        if not math.isfinite(low) or not math.isfinite(high):
            raise HTTPException(
                status_code=422,
                detail=f"Reference range for {feature} must contain finite numbers."
            )

        if low > high:
            raise HTTPException(
                status_code=422,
                detail=f"Invalid reference range for {feature}: low exceeds high."
            )

        if value < low:
            status = "LOW"
        elif value > high:
            status = "HIGH"
        else:
            status = "NORMAL"

        results[feature] = {
            "value": value,
            "reference_range": {
                "low": low,
                "high": high
            },
            "status": status
        }

    return {
        "results": results,
        "message": (
            "These interpretations are comparisons with supplied "
            "laboratory reference ranges, not medical diagnoses."
        )
    }



@app.post("/analyze")
def analyze_cbc(request: CBCAnalysisRequest):

    review_id = request.review_id

    # Retrieve the saved CBC review
    with sqlite3.connect(DB_PATH) as connection:
        connection.row_factory = sqlite3.Row

        saved_review = connection.execute(
            """
            SELECT values_json, ranges_json
            FROM reviews
            WHERE review_id = ?
            """,
            (review_id,)
        ).fetchone()

    if saved_review is None:
        raise HTTPException(
            status_code=404,
            detail="Review ID not found. Please review the CBC report again."
        )

    # Restore saved values and reference ranges
    values = json.loads(saved_review["values_json"])
    ranges = json.loads(saved_review["ranges_json"])

    # Identify features required by the original model
    missing_features = [
        feature for feature in FEATURES
        if feature not in values
    ]

    model_ready = len(missing_features) == 0

    anomaly_assessment = None

    # Run the original model only when all 20 features are available
    if model_ready:
        input_data = pd.DataFrame(
            [[values[feature] for feature in FEATURES]],
            columns=FEATURES
        )

        prediction = int(model.predict(input_data)[0])
        anomaly_score = float(
            model.decision_function(input_data)[0]
        )

        anomaly_result = (
            "ANOMALOUS"
            if prediction == -1
            else "NOT_FLAGGED_AS_ANOMALOUS"
        )

        anomaly_assessment = {
            "result": anomaly_result,
            "prediction": prediction,
            "anomaly_score": anomaly_score
        }

    # Compare available measurements with their reference ranges
    interpretations = {}

    for feature, value in values.items():

        if feature not in ranges:
            interpretations[feature] = {
                "value": value,
                "status": "REFERENCE_RANGE_UNAVAILABLE",
                "message": "No reference range was provided."
            }
            continue

        low = ranges[feature]["low"]
        high = ranges[feature]["high"]

        if value < low:
            status = "LOW"
        elif value > high:
            status = "HIGH"
        else:
            status = "NORMAL"

        interpretations[feature] = {
            "value": value,
            "reference_range": {
                "low": low,
                "high": high
            },
            "status": status
        }

    return {
        "review_id": review_id,
        "model_ready": model_ready,
        "missing_features": missing_features,
        "anomaly_assessment": anomaly_assessment,
        "cbc_interpretations": interpretations,
        "disclaimer": (
            "CBC Insight provides automated pattern assessment and "
            "reference-range comparisons. Results are not medical "
            "diagnoses and should be reviewed by a qualified healthcare professional."
        )
    }

    
@app.post("/upload-report")
async def upload_report(file: UploadFile = File(...)):

    allowed_types = {
        "image/jpeg": ".jpg",
        "image/png": ".png",
        "application/pdf": ".pdf"
    }

    if file.content_type not in allowed_types:
        raise HTTPException(
            status_code=415,
            detail="Only JPG, PNG, and PDF files are supported."
        )

    file_extension = allowed_types[file.content_type]
    filename = f"{uuid.uuid4().hex}{file_extension}"
    file_path = UPLOAD_DIR / filename

    total_size = 0

    try:
        with file_path.open("wb") as buffer:

            while True:
                chunk = await file.read(1024 * 1024)

                if not chunk:
                    break

                total_size += len(chunk)

                if total_size > MAX_UPLOAD_SIZE:
                    raise HTTPException(
                        status_code=413,
                        detail="File is too large. Maximum upload size is 10 MB."
                    )

                buffer.write(chunk)
                
            if not validate_file_content(file_path, file.content_type):
                raise HTTPException(
                    status_code=415,
                    detail="File content does not match the selected file type or is invalid."
            )

        return {
            "message": "CBC report uploaded successfully.",
            "filename": filename,
            "status": "UPLOADED"
        }

    except HTTPException:
        if file_path.exists():
            file_path.unlink()
        raise

    except Exception:
        if file_path.exists():
            file_path.unlink()

        raise HTTPException(
            status_code=500,
            detail="Unable to upload the CBC report."
        )

    finally:
        await file.close()



def extract_ocr_lines(image):

    ocr_data = pytesseract.image_to_data(
        image,
        output_type=Output.DICT,
        config="--oem 3 --psm 11"
    )
    
    print("\n--- OCR WORD COORDINATES ---")

    for i, word in enumerate(ocr_data["text"]):
        word = word.strip()

        if word:
            print(
                word,
                "LEFT:", ocr_data["left"][i],
                "TOP:", ocr_data["top"][i],
                "WIDTH:", ocr_data["width"][i],
                "HEIGHT:", ocr_data["height"][i],
                "CONF:", ocr_data["conf"][i]
            )

    words_by_row = []

    for i, word in enumerate(ocr_data["text"]):

        word = word.strip()

        if not word:
            continue

        left = ocr_data["left"][i]
        top = ocr_data["top"][i]
        height = ocr_data["height"][i]

        center_y = top + height / 2

        matched_row = None

        for row in words_by_row:
            if abs(row["center_y"] - center_y) <= 30:
                matched_row = row
                break

        if matched_row is None:
            matched_row = {
                "center_y": center_y,
                "words": []
            }
            words_by_row.append(matched_row)

        matched_row["words"].append((left, word))

    reconstructed_lines = []

    words_by_row.sort(key=lambda row: row["center_y"])

    for row in words_by_row:

        row["words"].sort(key=lambda item: item[0])

        reconstructed_line = " ".join(
            word for _, word in row["words"]
        )

        reconstructed_lines.append(reconstructed_line)

    return reconstructed_lines


def parse_cbc_text(text):
    parameter_map = {
        "wbc": "WBC",
        "wbc count": "WBC",
        "white blood cell": "WBC",
        "white blood cell count": "WBC",

        "lymphocytes": "LY%",
        "lymphocyte": "LY%",
        "lymphocyte percent": "LY%",

        "monocytes": "MO%",
        "monocyte": "MO%",
        "monocyte percent": "MO%",

        "neutrophils": "NE%",
        "neutrophil": "NE%",
        "segmenters": "NE%",
        "segs": "NE%",

        "eosinophils": "EO%",
        "eosinophil": "EO%",

        "basophils": "BA%",
        "basophil": "BA%",

        "rbc": "RBC",
        "rbc count": "RBC",
        "red blood cell": "RBC",
        "red blood cell count": "RBC",

        "hemoglobin": "HGB",
        "haemoglobin": "HGB",
        "hgb": "HGB",

        "hematocrit": "HCT",
        "haematocrit": "HCT",
        "hct": "HCT",

        "mcv": "MCV",
        "mch": "MCH",
        "mchc": "MCHC",
        "MCHC": "MCHC",

        "rdw": "RDW",
        "rdw cv": "RDW",
        "rdw-cv": "RDW",

        "platelet": "PLT",
        "platelets": "PLT",
        "platelet count": "PLT",
        "plt": "PLT",
        "Platelet Count": "PLT",

        "mpv": "MPV",
        "mean platelet volume": "MPV",

        # OCR spelling variations
        "manacytes": "MO%",
        "sesopnils": "BA%",
        "rematocnt": "HCT",
        "wcyy": "MCV",
        "ih": "MCH",
        "rdulcy": "RDW",
    }

    def find_parameter(label):
        label = re.sub(
            r"[^a-z0-9\s%-]",
            "",
            label.lower()
        )
        label = " ".join(label.split())

        if label in parameter_map:
            return parameter_map[label]

        matches = difflib.get_close_matches(
            label,
            parameter_map.keys(),
            n=1,
            cutoff=0.80
        )

        if matches:
            return parameter_map[matches[0]]

        return None

    extracted = {}
    unmatched = []

    pattern = re.compile(
        r"^\s*(.*?)\s+([LH])?\s*"
        r"(\d+(?:\.\d+)?)\s+"
        r".*?"
        r"(\d+(?:\.\d+)?)\s*-\s*"
        r"(\d+(?:\.\d+)?)\s*$"
    )

    for line in text.splitlines():

        clean_line = line.strip().strip("|").strip()

        match = pattern.match(clean_line)

        if not match:
            continue

        label = match.group(1).strip()

        label = re.sub(
            r"^[|;:,\s]+|[|;:,\s]+$",
            "",
            label
        )

        flag = match.group(2)

        if flag is None:
            flag_match = re.search(
                r"\s+([LH])$",
                label,
                re.IGNORECASE
            )

            if flag_match:
                flag = flag_match.group(1).upper()
                label = label[:flag_match.start()].strip()

        value = float(match.group(3))
        low = float(match.group(4))
        high = float(match.group(5))

        key = find_parameter(label)

        if key is None:
            unmatched.append({
                "line": line,
                "reason": "Unrecognized parameter name"
            })
            continue

        # Validate the reference range without changing it.
        range_warnings = []

        if low >= high:
            range_warnings.append(
                "Invalid reference range: lower bound is not less than upper bound."
            )

        if (
            value > 0
            and low > 0
            and low / value >= 5
            and high / value >= 5
        ):
            range_warnings.append(
                "Possible scale or decimal error in reference range. Verify original report."
            )

        if (
            low > 0
            and high / low >= 20
        ):
            range_warnings.append(
                "Unusually wide reference range. Verify original report."
            )

        extracted[key] = {
            "value": value,
            "reference_range": {
                "low": low,
                "high": high
            },
            "ocr_flag": flag,
            "requires_review": True,
            "range_requires_review": len(range_warnings) > 0,
            "range_warnings": range_warnings
        }

    return {
        "extracted_values": extracted,
        "unmatched_lines": unmatched
    }

def parse_paddle_cbc_text(items):
    number_pattern = re.compile(
        r"(?<![\d.])\d+(?:\.\d+)?"
    )
    
    valid_items = []
    lines = []
    
    parameter_aliases = {
        "WBC": [
            "wbc",
            "wbc count",
            "white blood cell",
            "white blood cells",
            "white blood cell count",
            "white blood cells count"
        ],
        "NE%": [
            "segmenter",
            "segmenters",
            "neutrophil",
            "neutrophils",
            "segs",
            "Segmenter",
            "Segmenters",
            "Neutrophil",
            "Neutrophils"
        ],
        "LY%": [
            "lymphocyte",
            "lymphocytes",
            "Lymphocyte",
            "Lymphocytes"
        ],
        "MO%": [
            "monocyte",
            "monocytes",
            "Monocyte",
            "Monocytes"
        ],
        "EO%": [
            "eosinophil",
            "eosinophils",
            "eosinophil percent",
            "Eosinophil",
            "Eosinophils",
        ],
        "BA%": [
            "basophil",
            "basophils",
            "Basophil",
            "Basophils",
        ],
        "RBC": [
            "rbc",
            "rbc count",
            "red blood cell",
            "red blood cells",
            "red blood cell count",
            "red blood cells count"
        ],
        "HGB": [
            "hemoglobin",
            "haemoglobin",
            "hgb",
            "hemoglobin concentration",
            "haemoglobin concentration"
        ],
        "HCT": [
            "hematocrit",
            "haematocrit",
            "hct",
            "hematocrit percentage",
            "haematocrit percentage",
            "hematocrit percent",
            "haematocrit percent",
            "Hematocrit",
            "Haematocrit",
            "Hct",
            "HCT"
        ],
        "MCV": [
            "mcv", 
            "mean corpuscular volume", 
            "mean cell volume", 
            "mean corpuscular volume (mcv)", 
            "mean cell volume (mcv)", 
            "Mean corpuscular volume", 
            "Mean cell volume", 
            "Mean corpuscular volume (MCV)", 
            "Mean cell volume (MCV)",
            "MCV (mean corpuscular volume)",
            "MCV (mean cell volume)",
            "Mean corpuscular volume (MCV)",
            "Mean cell volume (MCV)",
            "MCV"
            
        ],
        "MCH": [
            "mch", 
            "mean corpuscular hemoglobin",
            "mean cell hemoglobin",
            "mean corpuscular hemoglobin (mch)",
            "mean cell hemoglobin (mch)",
            "Mean corpuscular hemoglobin",
            "Mean cell hemoglobin",
            "Mean corpuscular hemoglobin (MCH)",
            "Mean cell hemoglobin (MCH)",
            "MCH (mean corpuscular hemoglobin)",
            "MCH (mean cell hemoglobin)",
            "Mean corpuscular hemoglobin (MCH)",
            "Mean cell hemoglobin (MCH)",
            "MCH"
        ],
        "MCHC": [
            "mchc", 
            "mean corpuscular hemoglobin concentration",
            "mean cell hemoglobin concentration",
            "mean corpuscular hemoglobin concentration (mchc)",
            "mean cell hemoglobin concentration (mchc)",
            "Mean corpuscular hemoglobin concentration",
            "Mean cell hemoglobin concentration",
            "Mean corpuscular hemoglobin concentration (MCHC)",
            "Mean cell hemoglobin concentration (MCHC)",
            "MCHC (mean corpuscular hemoglobin concentration)",
            "MCHC (mean cell hemoglobin concentration)",
            "Mean corpuscular hemoglobin concentration (MCHC)",
            "Mean cell hemoglobin concentration (MCHC)",
            "MCHC"
        ],
        "RDW": [
            "rdw", 
            "rdw cv", 
            "rdw-cv",
            "red cell distribution width",
            "red blood cell distribution width",
            "red cell distribution width (rdw)",
            "red blood cell distribution width (rdw)",
            "red cell distribution width (rdw cv)",
            "red blood cell distribution width (rdw cv)",
            "red cell distribution width (rdw-cv)",
            "red blood cell distribution width (rdw-cv)",
            "Red cell distribution width",
            "Red blood cell distribution width",
            "Red cell distribution width (RDW)",
            "Red blood cell distribution width (RDW)",
            "Red cell distribution width (RDW CV)",
            "Red blood cell distribution width (RDW CV)",
            "Red cell distribution width (RDW-CV)",
            "Red blood cell distribution width (RDW-CV)",
            "RDW (red cell distribution width)",
            "RDW (red blood cell distribution width)",
            "RDW (red cell distribution width CV)",
            "RDW (red blood cell distribution width CV)",
            "RDW (red cell distribution width-CV)",
            "RDW (red blood cell distribution width-CV)",
            "RDW CV (red cell distribution width)",
            "RDW CV (red blood cell distribution width)",
            "RDW-CV (red cell distribution width)",
            "RDW-CV (red blood cell distribution width)",
            "RDW-CV"
        ],
        "PLT": [
            "platelet",
            "platelets",
            "platelet count",
            "platelet counts",
            "plt",
            "platelet count (plt)",
            "platelet counts (plt)",
            "Platelet",
            "Platelets",
            "Platelet count",
            "Platelet counts",
            "Platelet count (PLT)",
            "Platelet counts (PLT)",
            "PLT (platelet count)",
            "PLT (platelet counts)",
            "PLT",
            "Platelet Count",
            "Platelet Counts",
            "Platelet Count (PLT)",
            "Platelet Counts (PLT)",
            "PLT (Platelet Count)",
            "PLT (Platelet Counts)",
        ],
        "MPV": [
            "mpv", 
            "mean platelet volume",
            "mean platelet volume (mpv)",
            "Mean platelet volume",
            "Mean platelet volume (MPV)",
            "MPV (mean platelet volume)",
            "Mean platelet volume (MPV)",
            "MPV"
        ]
    }


    def normalize(value):
        return re.sub(r"[^a-z0-9]", "", value.lower())

    normalized_aliases = {
        parameter: sorted(
            [normalize(alias) for alias in aliases],
            key=len,
            reverse=True
        )
        for parameter, aliases in parameter_aliases.items()
    }

    def find_parameter(text):
        normalized = normalize(text)

        matches = []

        for parameter, aliases in normalized_aliases.items():
            for alias in aliases:
                if normalized.startswith(alias):
                    matches.append((alias, parameter))

        if not matches:
            return None

        # Use the longest matching alias first.
        matches.sort(key=lambda item: len(item[0]), reverse=True)

        return matches[0][1]

    range_pattern = re.compile(
        r"(?<![\d.])"
        r"(\d+(?:\.\d+)?)"
        r"\s*[-–—]\s*"
        r"(\d+(?:\.\d+)?)"
    )

    # Keep only valid OCR items with usable coordinates.
    valid_items = []

    for item in items:
        if not isinstance(item, dict):
            continue

        if not item.get("text"):
            continue

        try:
            valid_items.append({
                **item,
                "x": float(item["x"]),
                "y": float(item["y"]),
                "height": float(item["height"])
            })
        except (KeyError, TypeError, ValueError):
            continue
    print("\n--- CBC OCR COORDINATES ---")

    for item in valid_items:
        print({
            "text": item["text"],
            "x": round(item["x"], 1),
            "y": round(item["y"], 1),
            "width": round(item.get("width", 0), 1),
            "height": round(item["height"], 1)
        })

    # Identify CBC labels independently of report layout.
    labels = []
    display_order = []

    for item in valid_items:
        parameter = find_parameter(item["text"])

        if parameter:
            labels.append({
                "parameter": parameter,
                "item": item
            })

    def spatial_score(label_item, candidate_item):
        dx = candidate_item["x"] - label_item["x"]
        dy = abs(candidate_item["y"] - label_item["y"])

        height = max(label_item["height"], 1.0)

        # Prefer candidates to the right on approximately
        # the same horizontal level.
        if dx >= 0:
            return (
                (dy / height) * 2
                + (dx / height) * 0.15
            )

        # Also consider candidates above or below the label.
        return (
            (abs(dx) / height) * 0.3
            + (dy / height)
            + 2
        )

    extracted = {}
    unmatched = []

    for label in labels:
        parameter = label["parameter"]
        label_item = label["item"]

        # Handle repeated labels by preferring the most specific label.
        matching_labels = [
            entry for entry in labels
            if entry["parameter"] == parameter
        ]

        if len(matching_labels) > 1:

            label_lengths = [
                (entry, len(normalize(entry["item"]["text"])))
                for entry in matching_labels
            ]

            longest_length = max(
                length for entry, length in label_lengths
            )

            most_specific_labels = [
                entry for entry, length in label_lengths
                if length == longest_length
            ]

            # If equally specific labels remain, manual review is required.
            if len(most_specific_labels) > 1:
                unmatched.append({
                    "parameter": parameter,
                    "line": label_item["text"],
                    "reason": (
                        "Multiple equally specific parameter labels detected. "
                        "Manual review required."
                    )
                })
                continue

            # Process only the most specific label.
            if label_item is not most_specific_labels[0]["item"]:
                continue

        value_candidates = []
        range_candidates = []

        for candidate_item in valid_items:

            candidate_text = candidate_item["text"].strip()

            # Check whether this OCR item contains a reference range.
            detected_ranges = list(
                range_pattern.finditer(candidate_text)
            )

            score = spatial_score(
                label_item,
                candidate_item
            )

            if detected_ranges:
                if len(detected_ranges) == 1:
                    match = detected_ranges[0]

                    low = float(match.group(1))
                    high = float(match.group(2))

                    if low <= high:
                        range_candidates.append({
                            "range": {
                                "low": low,
                                "high": high
                            },
                            "item": candidate_item
                        })

                continue

            # Extract a value from the same OCR item as the label.
            if candidate_item is label_item:
                remaining_text = candidate_text

                for alias in parameter_aliases[parameter]:
                    pattern = re.compile(
                        r"^\s*" + re.escape(alias),
                        re.IGNORECASE
                    )

                    if pattern.match(remaining_text):
                        remaining_text = pattern.sub(
                            "",
                            remaining_text,
                            count=1
                        )
                        break

                numbers = number_pattern.findall(
                    remaining_text
                )

                if len(numbers) == 1:
                    value_candidates.append({
                        "value": float(numbers[0]),
                        "score": -1,
                        "item": candidate_item
                    })

                continue

            # Do not use another CBC label as a value candidate.
            if find_parameter(candidate_text):
                continue

            # Ignore OCR items that contain multiple numbers.
            # Their meaning cannot safely be determined here.
            numbers = number_pattern.findall(candidate_text)

            if len(numbers) != 1:
                continue

            value_candidates.append({
                "value": float(numbers[0]),
                "score": score,
                "item": candidate_item
            })

        # Sort potential results by spatial proximity.
        value_candidates.sort(
            key=lambda candidate: candidate["score"]
        )

        if not value_candidates:
            unmatched.append({
                "parameter": parameter,
                "line": label_item["text"],
                "reason": "No nearby numerical result was identified."
            })
            continue

        best_candidate = value_candidates[0]

        # Reject candidates that are too far away.
        if best_candidate["score"] > 15:
            unmatched.append({
                "parameter": parameter,
                "line": label_item["text"],
                "reason": (
                    "No sufficiently close result candidate. "
                    "Manual review required."
                )
            })
            continue

        # If two candidates have very similar spatial scores,
        # do not automatically choose between them.
        if (
            len(value_candidates) > 1
            and best_candidate["score"] >= 0
            and abs(
                value_candidates[1]["score"]
                - best_candidate["score"]
            ) < 0.1
        ):
            unmatched.append({
                "parameter": parameter,
                "line": label_item["text"],
                "reason": (
                    "Multiple possible result values detected. "
                    "Manual review required."
                )
            })
            continue

        # Match the reference range immediately above the selected result.
        result_y = best_candidate["item"]["y"]


        # Match the reference range on the same horizontal row
        # as the selected result.
        result_item = best_candidate["item"]

        nearby_ranges = []

        for candidate in range_candidates:
            range_item = candidate["item"]

            vertical_distance = abs(
                range_item["y"] - result_item["y"]
            )

            # Reference ranges should be to the right of results
            # and vertically aligned with the corresponding row.
            if (
                range_item["x"] > result_item["x"]
                and vertical_distance <= 20
            ):
                nearby_ranges.append({
                    **candidate,
                    "score": vertical_distance
                })

        nearby_ranges.sort(
            key=lambda candidate: candidate["score"]
        )

        reference_range = None

        range_warnings = []


        if nearby_ranges:
            best_range = nearby_ranges[0]

            # Avoid automatic assignment when two ranges are
            # almost equally close to the result.
            if (
                len(nearby_ranges) > 1
                and abs(
                    nearby_ranges[1]["score"]
                    - best_range["score"]
                ) < 2
            ):
                range_warnings.append(
                    "Multiple possible reference ranges detected. "
                    "Manual verification required."
                )
            else:
                reference_range = best_range["range"]

        
        display_order.append({
            "parameter": parameter,
            "y": label_item["y"]
        })

        extracted[parameter] = {
            "value": float(best_candidate["value"]),
            "reference_range": reference_range,
            "ocr_flag": None,
            "requires_review": True,
            "range_requires_review": reference_range is None,
            "range_warnings": (
                range_warnings
                if range_warnings
                else (
                    []
                    if reference_range is not None
                    else ["Reference range was not confidently matched."]
                )
            )
        }

    return {
        "extracted_values": extracted,
        "unmatched_lines": unmatched,
        "display_order": sorted(
            display_order,
            key=lambda item: item["y"]
        )
    }
    
    
@app.post("/extract-text")
async def extract_text(file: UploadFile = File(...)):

    if file.content_type not in {"image/jpeg", "image/png"}:
        raise HTTPException(
            status_code=400,
            detail="Only JPG and PNG images are supported for OCR."
        )
    try:
        # Open uploaded image
        image = Image.open(file.file).convert("RGB")
        image_array = np.array(image)
        
        
        # Run PaddleOCR only once and reuse its positional results.
        paddle_start = time.perf_counter()

                # Correct slight photo rotation before OCR.
        image_array = deskew_cbc_image(image_array)

        # Run PaddleOCR on the corrected image.
        paddle_items = extract_paddle_items(image_array)

        paddle_elapsed = time.perf_counter() - paddle_start

        
        column_info = detect_paddle_columns(paddle_items)

        print("\n--- PADDLEOCR DETECTED COLUMNS ---")
        print(column_info)

        if column_info["status"] == "COLUMNS_DETECTED":
            print("\n--- PADDLEOCR COLUMN ASSIGNMENTS ---")

            for item in sorted(paddle_items, key=lambda x: (x["y"], x["x"])):
                assigned_column = None

                for column, boundary in column_info["boundaries"].items():
                    left = boundary["left"]
                    right = boundary["right"]

                    if (
                        (left is None or item["x"] >= left)
                        and
                        (right is None or item["x"] < right)
                    ):
                        assigned_column = column
                        break

                print(
                    f"{assigned_column or 'UNASSIGNED'}: "
                    f"{item['text']}"
                )



        # Reuse the same OCR output for parsing, text, and layout.

        # STEP 1: Detect the table columns.
        column_info = detect_paddle_columns(paddle_items)

        print("\n--- PADDLEOCR DETECTED COLUMNS ---")
        print(column_info)

        # STEP 2: Test label-to-result associations.
        association_results = test_paddle_row_association(
            paddle_items,
            column_info
        )

        # STEP 4: Preserve existing layout and text output.
        paddle_rows = group_paddle_items_into_rows(paddle_items)

        print("\n--- PADDLEOCR GROUPED ROWS ---")

        for index, row in enumerate(paddle_rows):
            print(
                f"ROW {index + 1}:",
                [item["text"] for item in row]
            )

        paddle_text = "\n".join(
            item["text"]
            for item in paddle_items
            if item.get("text")
        )
        
        print("\n--- PADDLEOCR ITEMS WITH COORDINATES ---")

        for item in paddle_items:
            print({
                "text": item.get("text"),
                "box": item.get("box"),
                "confidence": item.get("confidence")
            })
        
        paddle_parsed = parse_paddle_cbc_text(paddle_items)

        paddle_layout = paddle_items

        print("\n--- PADDLEOCR PROCESSING TIME ---")
        print(f"{paddle_elapsed:.2f} seconds")

        print("\n--- PADDLEOCR ASSOCIATION RESULTS ---")
        print(association_results)

        print("\n--- PADDLEOCR PARSED RESULTS ---")
        print(paddle_parsed)

        print("\n--- PADDLEOCR EXTRACTED VALUES ---")
        print(paddle_parsed["extracted_values"])

        print("\n--- PADDLEOCR TEXT TEST ---")
        print(paddle_text)

        # Convert RGB to grayscale
        gray = cv2.cvtColor(
            image_array,
            cv2.COLOR_RGB2GRAY
        )

        # Crop the table area
        height, width = gray.shape
        
        # Read parameter names from the left side of the CBC report
        label_region = gray[
            int(height * 0.05):int(height * 0.95),
            0:int(width * 0.45)
        ]

        label_region = cv2.resize(
            label_region,
            None,
            fx=3,
            fy=3,
            interpolation=cv2.INTER_CUBIC
        )

        label_region = cv2.GaussianBlur(
            label_region,
            (3, 3),
            0
        )

        label_region = cv2.adaptiveThreshold(
            label_region,
            255,
            cv2.ADAPTIVE_THRESH_GAUSSIAN_C,
            cv2.THRESH_BINARY,
            31,
            10
        )

        label_text = pytesseract.image_to_string(
            label_region,
            config="--oem 3 --psm 4"
        )

        print("\n--- CBC PARAMETER LABEL TEST ---")
        print(label_text)
        print("\n--- FULL IMAGE OCR TEST ---")

        full_image_text = pytesseract.image_to_string(
            gray,
            config="--oem 3 --psm 6"
        )

        print(full_image_text)

        table = gray[
            int(height * 0.05):int(height * 0.95),
            int(width * 0.02):int(width * 0.98)
        ]

        # Enlarge the image
        table = cv2.resize(
            table,
            None,
            fx=2,
            fy=2,
            interpolation=cv2.INTER_CUBIC
        )

        # Create a thresholded version
        binary = cv2.adaptiveThreshold(
            table,
            255,
            cv2.ADAPTIVE_THRESH_GAUSSIAN_C,
            cv2.THRESH_BINARY,
            31,
            10
        )

        # OCR Test 1: Grayscale, table layout
        text_psm6 = pytesseract.image_to_string(
            table,
            config="--oem 3 --psm 6"
        )

        # Extract text while preserving word positions
        ocr_lines = extract_ocr_lines(table)
        position_based_text = "\n".join(ocr_lines)

        # OCR Test 2: Grayscale, sparse text
        text_psm11 = pytesseract.image_to_string(
            table,
            config="--oem 3 --psm 11"
        )

        # OCR Test 3: Binary image, table layout
        text_binary = pytesseract.image_to_string(
            binary,
            config="--oem 3 --psm 6"
        )

        # Parse extracted text
        parsed = parse_cbc_text(text_binary)

        return {
            "filename": file.filename,
            "raw_ocr_text": text_binary,
            "parsed_results": paddle_parsed,
            "paddle_parsed_results": paddle_parsed,
            "association_diagnostics": association_results,

            "ocr_candidates": [
                {
                    "method": "grayscale_psm6",
                    "raw_text": text_psm6,
                    "parsed_results": parse_cbc_text(text_psm6)
                },
                {
                    "method": "grayscale_psm11",
                    "raw_text": text_psm11,
                    "parsed_results": parse_cbc_text(text_psm11)
                },
                {
                    "method": "binary_psm6",
                    "raw_text": text_binary,
                    "parsed_results": parsed
                },
                
                {
                    "method": "position_based_psm11",
                    "raw_text": position_based_text,
                    "parsed_results": parse_cbc_text(position_based_text)
                },
                
                {
                    "method": "paddle_ocr",
                    "raw_text": paddle_text,
                    "parsed_results": parse_paddle_cbc_text(paddle_items)
                }
                
            ],

            "position_based_lines": ocr_lines,
            "status": "OCR_COMPLETED_REQUIRES_REVIEW"
        }

    except Exception as e:
        traceback.print_exc()
        raise HTTPException(
            status_code=400,
            detail=f"Unable to process this image: {str(e)}"
        )

    finally:
        await file.close()



def deskew_cbc_image(image_array):
    """
    Detect and correct slight document rotation using long,
    near-horizontal lines in the report.
    """

    import cv2
    import numpy as np

    if image_array is None:
        return image_array

    height, width = image_array.shape[:2]

    # Convert to grayscale for line detection.
    if len(image_array.shape) == 3:
        gray = cv2.cvtColor(image_array, cv2.COLOR_RGB2GRAY)
    else:
        gray = image_array.copy()

    gray = cv2.GaussianBlur(gray, (3, 3), 0)
    edges = cv2.Canny(gray, 50, 150, apertureSize=3)

    lines = cv2.HoughLinesP(
        edges,
        rho=1,
        theta=np.pi / 180,
        threshold=80,
        minLineLength=max(80, int(width * 0.20)),
        maxLineGap=20
    )

    if lines is None:
        print("DESKEW: No reliable horizontal lines detected.")
        return image_array

    angles = []

    for line in lines:
        x1, y1, x2, y2 = line[0]

        angle = np.degrees(
            np.arctan2(y2 - y1, x2 - x1)
        )

        # Ignore vertical lines and unusually steep segments.
        if abs(angle) <= 15:
            angles.append(angle)

    if not angles:
        print("DESKEW: No suitable lines found.")
        return image_array

    # Median reduces the effect of incorrectly detected lines.
    skew_angle = float(np.median(angles))

    print(f"DETECTED PHOTO SKEW: {skew_angle:.2f} degrees")

    # Avoid unnecessary rotation for an almost-straight image.
    if abs(skew_angle) < 0.15:
        print("DESKEW: Image is already sufficiently straight.")
        return image_array

    center = (width // 2, height // 2)

    rotation_matrix = cv2.getRotationMatrix2D(
        center,
        skew_angle,
        1.0
    )

    border_value = (
        (255, 255, 255)
        if len(image_array.shape) == 3
        else 255
    )

    corrected = cv2.warpAffine(
        image_array,
        rotation_matrix,
        (width, height),
        flags=cv2.INTER_CUBIC,
        borderMode=cv2.BORDER_CONSTANT,
        borderValue=border_value
    )

    print("DESKEW: Image rotation correction applied.")

    return corrected



def extract_paddle_items(image_array):
    if paddle_ocr is None:
        return []

    try:
        results = paddle_ocr.predict(input=image_array)
        items = []

        for result in results:
            data = result.json.get("res", {})

            texts = data.get("rec_texts", [])
            boxes = data.get("rec_boxes", [])
            scores = data.get("rec_scores", [])

            for i, text in enumerate(texts):
                if i >= len(boxes):
                    continue

                x1, y1, x2, y2 = boxes[i]

                items.append({
                    "text": str(text).strip(),

                    # Center coordinates
                    "x": (x1 + x2) / 2,
                    "y": (y1 + y2) / 2,

                    # Original bounding box
                    "x1": float(x1),
                    "y1": float(y1),
                    "x2": float(x2),
                    "y2": float(y2),

                    # Dimensions
                    "width": float(x2 - x1),
                    "height": float(y2 - y1),

                    # OCR confidence
                    "confidence": (
                        float(scores[i])
                        if i < len(scores)
                        else 0.0
                    )
                })

        return items

    except Exception as e:
        print(f"PaddleOCR positional extraction error: {e}")
        return []



def group_paddle_items_into_rows(items):
    """
    Group OCR text boxes into horizontal table rows.

    Uses bounding-box vertical overlap and adaptive
    text-box dimensions instead of fixed pixel distances.
    """

    if not items:
        return []

    def box_top(item):
        return float(item.get("y1", item["y"] - item.get("height", 20) / 2))

    def box_bottom(item):
        return float(item.get("y2", item["y"] + item.get("height", 20) / 2))

    def box_height(item):
        return max(1.0, box_bottom(item) - box_top(item))

    def overlap_ratio(item, row):
        item_top = box_top(item)
        item_bottom = box_bottom(item)

        row_top = min(box_top(existing) for existing in row)
        row_bottom = max(box_bottom(existing) for existing in row)

        overlap = max(
            0.0,
            min(item_bottom, row_bottom) -
            max(item_top, row_top)
        )

        smaller_height = min(
            box_height(item),
            row_bottom - row_top
        )

        return overlap / max(smaller_height, 1.0)

    # Process items from top to bottom.
    sorted_items = sorted(
        items,
        key=lambda item: (
            item["y"],
            item["x"]
        )
    )

    rows = []

    for item in sorted_items:
        best_row = None
        best_score = 0.0

        for row in rows:
            row_center = sorted(
                existing["y"] for existing in row
            )[len(row) // 2]

            row_median_height = sorted(
                box_height(existing) for existing in row
            )[len(row) // 2]

            center_distance = abs(item["y"] - row_center)

            overlap = overlap_ratio(item, row)

            # Adaptive alignment tolerance based on OCR box sizes.
            tolerance = 0.65 * max(
                box_height(item),
                row_median_height
            )

            # Require actual vertical overlap or close alignment.
            if overlap >= 0.30 or center_distance <= tolerance:
                score = max(
                    overlap,
                    1.0 - center_distance / max(tolerance, 1.0)
                )

                if score > best_score:
                    best_score = score
                    best_row = row

        if best_row is None:
            rows.append([item])
        else:
            best_row.append(item)

    # Sort the items within each row from left to right.
    for row in rows:
        row.sort(key=lambda item: item["x"])

    # Sort rows from top to bottom.
    rows.sort(
        key=lambda row: (
            sum(item["y"] for item in row) / len(row)
        )
    )

    return rows


def detect_paddle_columns(items):
    """
    Detect table columns using recognized headings.
    If the parameter heading is missing, infer its position
    from recognized CBC measurement labels.
    """

    import re
    from statistics import median

    def normalize(text):
        return re.sub(
            r"[^a-z0-9]+",
            " ",
            text.lower()
        ).strip()

    header_aliases = {
        "parameter": [
            "test",
            "parameter",
            "investigation",
            "test name",
            "examination"
        ],
        "flag": [
            "flag",
            "status"
        ],
        "result": [
            "result",
            "results",
            "value",
            "observed value"
        ],
        "unit": [
            "unit",
            "units"
        ],
        "reference_range": [
            "reference range",
            "normal range",
            "biological reference interval"
        ]
    }

    # Recognized CBC labels used to infer an unlabeled
    # parameter column.
    cbc_labels = {
        "wbc count",
        "white blood cells count",
        "white blood cell count",
        "segmenters",
        "neutrophils",
        "neutrophil",
        "lymphocytes",
        "lymphocyte",
        "monocytes",
        "monocyte",
        "eosinophils",
        "eosinophil",
        "basophils",
        "basophil",
        "rbc count",
        "red blood cells count",
        "red blood cell count",
        "hemoglobin",
        "haemoglobin",
        "hematocrit",
        "haematocrit",
        "mcv",
        "mch",
        "mchc",
        "rdw",
        "rdw cv",
        "rdw cv percent",
        "rdw cv percentage",
        "platelet count",
        "platelets",
        "platelet",
        "mpv",
        "MCHC",
        "MCV",
        "MCH",
        "RDW",
        "RDW-CV",
        "RDW CV",
        "Platelet Count",
        "Platelet Counts",
        "Mean Corpuscular Volume",
        "Mean Corpuscular Hemoglobin"
    }

    detected = {}

    # 1. Detect column headings belonging to the same header row.
    heading_candidates = []

    for column, aliases in header_aliases.items():

        matches = [
            item for item in items
            if normalize(item["text"]) in aliases
        ]

        for item in matches:
            heading_candidates.append({
                "column": column,
                "x": item["x"],
                "y": item["y"],
                "confidence": item.get("confidence", 0),
                "text": item["text"]
            })

    # Group headings by vertical proximity.
    header_groups = []

    for candidate in sorted(
        heading_candidates,
        key=lambda item: item["y"]
    ):

        matching_group = None

        for group in header_groups:

            average_y = median(
                item["y"] for item in group
            )

            if abs(candidate["y"] - average_y) <= 30:
                matching_group = group
                break

        if matching_group is None:
            header_groups.append([candidate])
        else:
            matching_group.append(candidate)

    # Select the group containing the most distinct headings.
    if header_groups:

        best_group = max(
            header_groups,
            key=lambda group: len(
                set(item["column"] for item in group)
            )
        )

        for candidate in best_group:

            column = candidate["column"]

            existing = detected.get(column)

            if existing is None or candidate["confidence"] > existing["confidence"]:
                detected[column] = {
                    "x": candidate["x"],
                    "confidence": candidate["confidence"],
                    "y": candidate["y"]
                }

    # 2. Infer the parameter column if its heading is absent.
    if "parameter" not in detected and "result" in detected:
        result_x = detected["result"]["x"]

        label_items = [
            item for item in items
            if normalize(item["text"]) in cbc_labels
            and item["x"] < result_x
        ]

        if len(label_items) >= 2:
            parameter_center = median(
                item["x"] for item in label_items
            )

            if parameter_center < result_x:
                detected["parameter"] = {
                    "x": parameter_center,
                    "confidence": 0,
                    "y": None
                }

    # 3. Require parameter and result columns.
    required_columns = [
        "parameter",
        "result"
    ]

    if not all(
        column in detected
        for column in required_columns
    ):
        return {
            "detected": detected,
            "boundaries": {},
            "status": "COLUMN_HEADERS_NOT_RELIABLY_DETECTED"
        }

    # 4. Calculate boundaries from horizontal positions.
    ordered_columns = sorted(
        detected.items(),
        key=lambda entry: entry[1]["x"]
    )

    boundaries = {}

    for index, (column, column_info) in enumerate(ordered_columns):
        center = column_info["x"]

        left = (
            (
                ordered_columns[index - 1][1]["x"] + center
            ) / 2
            if index > 0
            else None
        )

        right = (
            (
                center + ordered_columns[index + 1][1]["x"]
            ) / 2
            if index < len(ordered_columns) - 1
            else None
        )

        boundaries[column] = {
            "left": left,
            "right": right,
            "center": center
        }

    return {
        "detected": detected,
        "boundaries": boundaries,
        "status": "COLUMNS_DETECTED"
    }


def test_paddle_row_association(items, column_info):
    """
    Diagnostic only:
    Associate parameter labels, results, and reference ranges
    using detected columns and one-to-one vertical matching.
    """

    import re

    aliases = {
        "HGB": ["hemoglobin", "haemoglobin"],
        "HCT": ["hematocrit", "haematocrit"],
        "WBC": ["wbc", "wbc count", "white blood cells count"],
        "NE%": ["segmenters", "neutrophils", "neutrophil"],
        "LY%": ["lymphocytes", "lymphocyte"],
        "EO%": ["eosinophils", "eosinophil"],
        "MO%": ["monocytes", "monocyte"],
        "BA%": ["basophils", "basophil"],
        "PLT": ["platelet count", "platelets"]
    }

    def normalize(text):
        return re.sub(
            r"[^a-z0-9]+",
            " ",
            text.lower()
        ).strip()

    def get_number(item):
        match = re.fullmatch(
            r"\s*(\d+(?:\.\d+)?)\s*",
            item["text"]
        )
        return float(match.group(1)) if match else None

    def get_range(item):
        match = re.fullmatch(
            r"\s*(\d+(?:\.\d+)?)\s*[-–]\s*"
            r"(\d+(?:\.\d+)?)\s*",
            item["text"]
        )

        if match:
            return {
                "low": float(match.group(1)),
                "high": float(match.group(2))
            }

        return None

    if column_info["status"] != "COLUMNS_DETECTED":
        print("Cannot test: table columns were not detected.")
        return []

    detected = column_info["detected"]
    boundaries = column_info["boundaries"]

    def in_column(item, column):
        boundary = boundaries.get(column)

        if not boundary:
            return False

        left = boundary["left"]
        right = boundary["right"]

        return (
            (left is None or item["x"] >= left)
            and
            (right is None or item["x"] < right)
        )

    # Find the actual table heading row.
    heading_names = {
        "test", "flag", "result", "unit", "reference range",
        "parameter", "investigation", "test name", "results",
        "value", "units", "normal range"
    }

    heading_items = [
        item for item in items
        if normalize(item["text"]) in heading_names
    ]

    if not heading_items:
        print("Cannot test: table heading row not found.")
        return []

    header_y = max(item["y"] for item in heading_items)

    # Only consider content below the table headings.
    table_items = [
        item for item in items
        if item["y"] > header_y
    ]

    # Find recognized parameter labels.
    label_lookup = {
        normalize(alias): parameter
        for parameter, names in aliases.items()
        for alias in names
    }

    labels = []

    for item in table_items:
        if not in_column(item, "parameter"):
            continue

        parameter = label_lookup.get(normalize(item["text"]))

        if parameter:
            labels.append({
                "parameter": parameter,
                "item": item
            })

    labels.sort(key=lambda entry: entry["item"]["y"])

    # Collect numerical results and reference ranges separately.
    values = [
        item for item in table_items
        if in_column(item, "result")
        and get_number(item) is not None
    ]

    ranges = [
        item for item in table_items
        if in_column(item, "reference_range")
        and get_range(item) is not None
    ]

    values.sort(key=lambda item: item["y"])
    ranges.sort(key=lambda item: item["y"])

    used_values = set()
    used_ranges = set()

    associations = []

    for label in labels:
        label_item = label["item"]

        # Find the closest unused result below this label.
        value_candidates = [
            (index, item)
            for index, item in enumerate(values)
            if index not in used_values
            and 0 < item["y"] - label_item["y"] <= 40
        ]

        if not value_candidates:
            associations.append({
                "parameter": label["parameter"],
                "value": None,
                "reference_range": None,
                "status": "RESULT_NOT_CONFIDENTLY_MATCHED"
            })
            continue

        value_index, value_item = min(
            value_candidates,
            key=lambda pair: pair[1]["y"] - label_item["y"]
        )

        used_values.add(value_index)

        # Find the closest unused reference range below the result.
        range_candidates = [
            (index, item)
            for index, item in enumerate(ranges)
            if index not in used_ranges
            and 0 < item["y"] - value_item["y"] <= 35
        ]

        range_item = None

        if range_candidates:
            range_index, range_item = min(
                range_candidates,
                key=lambda pair: pair[1]["y"] - value_item["y"]
            )

            used_ranges.add(range_index)

        associations.append({
            "parameter": label["parameter"],
            "label_text": label_item["text"],
            "value": get_number(value_item),
            "reference_range": (
                get_range(range_item)
                if range_item else None
            ),
            "label_y": label_item["y"],
            "value_y": value_item["y"],
            "status": (
                "MATCHED"
                if range_item
                else "MATCHED_WITHOUT_REFERENCE_RANGE"
            )
        })

    print("\n--- PADDLEOCR ONE-TO-ONE ASSOCIATION TEST ---")

    for association in associations:
        print(association)

    unused_values = [
        item["text"]
        for index, item in enumerate(values)
        if index not in used_values
    ]

    unused_ranges = [
        item["text"]
        for index, item in enumerate(ranges)
        if index not in used_ranges
    ]

    print("\nUNMATCHED RESULTS:", unused_values)
    print("UNMATCHED REFERENCE RANGES:", unused_ranges)

    return associations


def build_paddle_parsed_result(associations):
    extracted = {}

    for item in associations:
        parameter = item.get("parameter")
        value = item.get("value")

        if not parameter or value is None:
            continue

        reference_range = item.get("reference_range")

        extracted[parameter] = {
            "value": float(value),
            "reference_range": reference_range,
            "ocr_flag": None,
            "requires_review": True,
            "range_requires_review": reference_range is None,
            "range_warnings": (
                []
                if reference_range is not None
                else ["Reference range was not confidently matched."]
            )
        }

    missing_features = [
        feature
        for feature in REQUIRED_CBC_FEATURES
        if feature not in extracted
    ]

    return {
        "extracted_values": extracted,
        "missing_features": missing_features,
        "ready_for_analysis": len(missing_features) == 0,
        "status": "POSITIONAL_EXTRACTION_REQUIRES_REVIEW"
    }


def parse_paddle_cbc_items(items):
    import re

    aliases = {
        "WBC": ["wbc count", "wbc"],
        "NE%": ["segmenters", "neutrophils", "neutrophil"],
        "LY%": ["lymphocytes", "lymphocyte"],
        "MO%": ["monocytes", "monocyte"],
        "EO%": ["eosinophils", "eosinophil"],
        "BA%": ["basophils", "basophil"],
        "RBC": ["rbc count", "red blood cell count", "rbc"],
        "HGB": ["hemoglobin", "haemoglobin"],
        "HCT": ["hematocrit", "haematocrit"],
        "MCV": ["mcv"],
        "MCH": ["mch"],
        "MCHC": ["mchc"],
        "RDW": ["rdw-cv", "rdw"],
        "PLT": ["platelet count", "platelets"],
        "MPV": ["mpv"]
    }

    def normalize(text):
        return re.sub(r"[^a-z0-9]+", " ", text.lower()).strip()

    def get_number(item):
        match = re.fullmatch(
            r"\s*(\d+(?:\.\d+)?)\s*",
            item["text"]
        )
        return float(match.group(1)) if match else None

    def get_range(item):
        match = re.fullmatch(
            r"\s*(\d+(?:\.\d+)?)\s*[-–]\s*(\d+(?:\.\d+)?)\s*",
            item["text"]
        )
        if match:
            return {
                "low": float(match.group(1)),
                "high": float(match.group(2))
            }
        return None

    results = {}

    for parameter, names in aliases.items():
        matching_labels = [
            item for item in items
            if normalize(item["text"]) in [
                normalize(name) for name in names
            ]
        ]

        candidates = []

        for label in matching_labels:
            nearby_values = [
                item for item in items
                if item["x"] > label["x"]
                and get_number(item) is not None
                and abs(item["y"] - label["y"]) <= 45
            ]

            if not nearby_values:
                continue

            value_item = min(
                nearby_values,
                key=lambda item: abs(item["y"] - label["y"])
            )

            nearby_ranges = [
                item for item in items
                if item["x"] > value_item["x"]
                and get_range(item) is not None
                and abs(item["y"] - value_item["y"]) <= 45
            ]

            range_item = None

            if nearby_ranges:
                range_item = min(
                    nearby_ranges,
                    key=lambda item: abs(item["y"] - value_item["y"])
                )

            candidates.append({
                "value": get_number(value_item),
                "reference_range": (
                    get_range(range_item) if range_item else None
                ),
                "label_distance": abs(label["y"] - value_item["y"]),
                "value_confidence": value_item["confidence"],
                "range_confidence": (
                    range_item["confidence"] if range_item else None
                )
            })

        if candidates:
            best = min(
                candidates,
                key=lambda item: item["label_distance"]
            )

            results[parameter] = {
                "value": best["value"],
                "reference_range": best["reference_range"],
                "requires_review": True,
                "range_requires_review": (
                    best["reference_range"] is None
                ),
                "ocr_confidence": best["value_confidence"]
            }

    all_features = [
        "WBC", "LY%", "MO%", "NE%", "EO%", "BA%",
        "LY#", "MO#", "NE#", "EO#", "BA#",
        "RBC", "HGB", "HCT", "MCV", "MCHC",
        "MCH", "RDW", "PLT", "MPV"
    ]

    missing_features = [
        feature for feature in all_features
        if feature not in results
    ]

    return {
        "extracted_values": results,
        "missing_features": missing_features,
        "ready_for_analysis": len(missing_features) == 0,
        "status": "POSITIONAL_EXTRACTION_REQUIRES_REVIEW"
    }


@app.post("/review-report")
async def review_report(request: CBCReviewRequest):

    # Check whether all submitted parameter names are valid
    unknown_features = [
        key for key in request.values
        if key not in REQUIRED_CBC_FEATURES
    ]

    if unknown_features:
        raise HTTPException(
            status_code=400,
            detail={
                "message": "Unknown CBC parameter names.",
                "unknown_features": unknown_features
            }
        )
        
    for key, value in request.values.items():
        if not math.isfinite(value) or value < 0:
            raise HTTPException(
                status_code=400,
                detail=f"Invalid measurement for {key}. "
                    "Values must be finite and non-negative."
            )

    # Validate reference ranges
    for key, reference in request.reference_ranges.items():
        
        if key not in request.values:
            raise HTTPException(
                status_code=400,
                detail=f"Reference range provided without a CBC value for {key}."
            )

        if key not in REQUIRED_CBC_FEATURES:
            raise HTTPException(
                status_code=400,
                detail=f"Unknown reference range parameter: {key}"
            )

        if ( not math.isfinite(reference.low) or not math.isfinite(reference.high) or reference.low < 0 or reference.high < 0 ):
            raise HTTPException(
                status_code=400,
                detail=f"Invalid reference range for {key}."
            )

        if reference.low > reference.high:
            raise HTTPException(
                status_code=400,
                detail=f"Reference range low value exceeds high value for {key}."
            )

    # Identify missing model features
    missing_features = [
        feature for feature in REQUIRED_CBC_FEATURES
        if feature not in request.values
    ]
    
    missing_reference_ranges = [
        feature for feature in request.values
        if feature not in request.reference_ranges
    ]

    ready_for_analysis = (
        request.review_confirmed
        and len(request.values) > 0
        and len(missing_reference_ranges) == 0
    )

    model_ready = len(missing_features) == 0

    review_id = None

    if ready_for_analysis:
        review_id = str(uuid.uuid4())

        values_json = json.dumps(request.values)

        ranges_json = json.dumps({
            key: {
                "low": reference.low,
                "high": reference.high
            }
            for key, reference in request.reference_ranges.items()
        })

        with sqlite3.connect(DB_PATH, timeout=30) as connection:
            connection.execute(
                """
                INSERT INTO reviews (
                    review_id,
                    values_json,
                    ranges_json
                )
                VALUES (?, ?, ?)
                """,
                (review_id, values_json, ranges_json)
            )
        
    if not request.review_confirmed:
        user_message = (
            "Please review and confirm the extracted CBC measurements."
        )
        next_step = (
            "Verify the values and reference ranges before confirming."
        )

    elif missing_reference_ranges:
        user_message = (
            "Some CBC measurements are missing reference ranges."
        )
        next_step = (
            "Enter the correct reference ranges from the laboratory report."
        )

    elif missing_features:
        user_message = (
            "CBC review saved. Some measurements are unavailable, "
            "so machine learning analysis cannot be performed."
        )
        next_step = (
            "You can still view reference-range comparisons for "
            "the measurements provided."
        )

    else:
        user_message = (
            "CBC review completed. Your report is ready for analysis."
        )
        next_step = (
            "Submit the review ID to the analysis endpoint."
        )



    return {
        "user_message": user_message,
        "next_step": next_step,
        "message": "CBC review completed.",
        "review_id": review_id,
        "review_confirmed": request.review_confirmed,
        "extracted_values": request.values,
        "reference_ranges": request.reference_ranges,
        "missing_features": missing_features,
        "missing_reference_ranges": missing_reference_ranges,
        "ready_for_analysis": ready_for_analysis,
        "model_ready": model_ready,
        "status": (
            "READY_FOR_ANALYSIS"
            if ready_for_analysis
            else "REVIEW_INCOMPLETE"
        )
    }