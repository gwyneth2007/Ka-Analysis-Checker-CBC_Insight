
import cv2
import numpy as np

# Load the sample CBC report
image = cv2.imread(
    "backend/uploads/47e3da2ae1a44d9da757ddaea8b95869.jpg"
)

if image is None:
    raise FileNotFoundError("Sample CBC image not found.")

# Convert to grayscale
gray = cv2.cvtColor(image, cv2.COLOR_BGR2GRAY)

# Crop the table
height, width = gray.shape

table = gray[
    int(height * 0.35):int(height * 0.89),
    int(width * 0.02):int(width * 0.98)
]

# Convert to binary
binary = cv2.adaptiveThreshold(
    table,
    255,
    cv2.ADAPTIVE_THRESH_GAUSSIAN_C,
    cv2.THRESH_BINARY_INV,
    31,
    10
)

# Detect horizontal lines
kernel = cv2.getStructuringElement(
    cv2.MORPH_RECT,
    (80, 1)
)

horizontal_lines = cv2.morphologyEx(
    binary,
    cv2.MORPH_OPEN,
    kernel
)

# Save diagnostic image
# Save diagnostic images
cv2.imwrite("table_binary.png", binary)
cv2.imwrite("table_detection.png", horizontal_lines)

print("Table detection completed.")
print("Original image size:", image.shape)
print("Cropped table size:", table.shape)
print("Detected white pixels:", cv2.countNonZero(horizontal_lines))
print("Binary image saved as table_binary.png")
print("Detection image saved as table_detection.png")
