#!/bin/bash
set -e

# --- Configuration ---
INPUT_FILE="Introduction.pdf" #Name of the PDF file
OUTPUT_FILE="final_print_ready.pdf"
TEMP_DIR="./pdf_workdir"
DENSITY=300 # High quality for printing

# --- Setup ---
mkdir -p "$TEMP_DIR"

# Check for required tools
if ! command -v pdfinfo &> /dev/null || ! command -v pdfunite &> /dev/null; then
    echo "Error: poppler-utils not found. Install with: sudo apt install poppler-utils"
    exit 1
fi

# Get total page count
TOTAL_PAGES=$(pdfinfo "$INPUT_FILE" | grep Pages | awk '{print $2}')
echo "Processing $TOTAL_PAGES pages..."

# --- Processing Loop ---
# We process in 10-page chunks to prevent SIGKILL/Memory errors
for ((i=0; i<$TOTAL_PAGES; i+=10)); do
    end=$((i+9))
    if [ $end -ge $TOTAL_PAGES ]; then
        end=$((TOTAL_PAGES-1))
    fi

    echo "Current Batch: Pages $i to $end..."

    # 1. -background white -alpha remove: Flattens layers to stop 'hollowing'
    # 2. -sharpen 0x1: Hardens edges of thin fonts
    # 3. -negate -lat 20x20+10% -negate: Local adaptive thresholding
    # 4. -compress Group4: Standard B&W fax-style compression (very small file size)

    magick -density $DENSITY "$INPUT_FILE[$i-$end]" \
    -background white -alpha remove \
    -colorspace gray \
    -sharpen 0x1 \
    -negate -lat 20x20+10% -negate \
    -compress Group4 "$TEMP_DIR/part_$(printf "%04d" $i).pdf"
done

# --- Finalize ---
echo "Merging parts into $OUTPUT_FILE..."
pdfunite "$TEMP_DIR"/part_*.pdf "$OUTPUT_FILE"

echo "Cleaning up..."
rm -rf "$TEMP_DIR"

echo "Success! File saved as $OUTPUT_FILE"
