#!/bin/bash

# Test script for create-empty-vault.sh

# === Manual Test Procedure ===
# For a quick manual verification:
# 1. cd /path/to/scripts/bash
# 2. chmod +x create-empty-vault.sh
# 3. ./create-empty-vault.sh --size 1 --output ~/Desktop/ManualTestVault
# 4. Enter 'testpassword' (or any password) when prompted.
# 5. Confirm the password.
# 6. Type 'y' to proceed with creation.
# 7. Verify 'ManualTestVault.sparseimage' appears on the Desktop.
# 8. (Optional) Mount: hdiutil attach ~/Desktop/ManualTestVault.sparseimage
# 9. (Optional) Check mount: ls /Volumes/ManualTestVault
# 10. (Optional) Unmount: hdiutil detach /Volumes/ManualTestVault
# 11. (Cleanup) rm -f ~/Desktop/ManualTestVault.sparseimage
# === End Manual Test Procedure ===

# --- Configuration ---
SCRIPT_DIR=$(dirname "$0")
VAULT_SCRIPT="${SCRIPT_DIR}/create-empty-vault.sh"
TEST_COUNT=0
FAIL_COUNT=0

# Check if the vault script exists and is executable
if [ ! -x "$VAULT_SCRIPT" ]; then
    echo "❌ Error: Vault script '$VAULT_SCRIPT' not found or not executable."
    echo "Please ensure it's in the same directory or in your PATH and has execute permissions."
    exit 1
fi

# Define colors for output (simplified for test runner)
GREEN='\033[0;32m'
RED='\033[0;31m'
YELLOW='\033[0;33m'
NC='\033[0m' # No Color

# --- Test Runner ---
# Usage: run_test "Desc" <ExpectedExit> "<InputString>" <script_args...>
# InputString should contain password, confirm password, confirmation 'y'/'n', separated by newlines
run_test() {
    local description="$1"
    local expected_exit_code="$2"
    local input_string="$3"
    shift 3 # Remove desc, exit code, input string from args
    local args=("$@")
    local output_log
    local exit_code

    ((TEST_COUNT++))
    echo -e "\n--- Test ${TEST_COUNT}: ${description} ---"

    # Run the script, capturing output and exit code
    echo "Running: echo -e \"${input_string}\" | $VAULT_SCRIPT ${args[*]}"
    output_log=$(echo -e "${input_string}" | "$VAULT_SCRIPT" "${args[@]}" 2>&1)
    exit_code=$?
    echo " -> Exit Code: $exit_code (Expected: $expected_exit_code)"
    # Uncomment to see full output for debugging
    # echo "--- Script Output ---"
    # echo "$output_log"
    # echo "---------------------"

    if [ "$exit_code" -ne "$expected_exit_code" ]; then
        echo -e "❌ ${RED}FAIL:${NC} Unexpected exit code."
        echo "--- Script Output ---"
        echo "$output_log" # Show output on failure
        echo "---------------------"
        ((FAIL_COUNT++))
        return 1 # Indicate failure
    fi
    # Check if output contains unexpected script errors if exit code was 0 but shouldn't be? (Optional)
    return 0 # Indicate success so far
}

# --- Helper Verification Functions ---
assert_exists() {
    if [ ! -e "$1" ]; then
        echo -e "❌ ${RED}FAIL:${NC} Expected '$1' to exist."
        ((FAIL_COUNT++))
        return 1
    fi
    echo -e "✔️ ${GREEN}Verified:${NC} '$1' exists."
    return 0
}
assert_not_exists() {
    if [ -e "$1" ]; then
        echo -e "❌ ${RED}FAIL:${NC} Expected '$1' to NOT exist."
        ((FAIL_COUNT++))
        return 1
    fi
     echo -e "✔️ ${GREEN}Verified:${NC} '$1' does not exist."
    return 0
}

# Time a command execution
time_command() {
    local start_time end_time duration description="$1"
    shift
    
    echo "Timing: $description"
    start_time=$(date +%s.%N)
    "$@"
    local exit_code=$?
    end_time=$(date +%s.%N)
    
    # Calculate duration in seconds with millisecond precision
    duration=$(echo "$end_time - $start_time" | bc)
    echo -e "⏱️ ${GREEN}Time:${NC} $duration seconds"
    
    return $exit_code
}

# --- Setup & Cleanup ---
BASE_TMP_DIR=$(mktemp -d -t create_vault_test_XXXXXX)
cleanup() {
  echo -e "\nCleaning up temporary directory: $BASE_TMP_DIR"
  # Make files writable before removing to avoid potential permission errors from created images/dirs
  chmod -R u+w "$BASE_TMP_DIR" 2>/dev/null || true
  
  # Ensure all images are detached before cleanup
  hdiutil detach "/Volumes/EncryptionTest" >/dev/null 2>&1 || true
  hdiutil detach "/Volumes/PerformanceTest" >/dev/null 2>&1 || true
  
  rm -rf "$BASE_TMP_DIR"
  echo "Cleanup complete."
}
trap cleanup EXIT

# Define standard inputs for successful runs
STD_PASS="testpassword"
STD_INPUT_Y="${STD_PASS}\n${STD_PASS}\ny" # Pass, Confirm Pass, Yes to proceed
STD_INPUT_N="${STD_PASS}\n${STD_PASS}\nn" # Pass, Confirm Pass, No to proceed

# --- Test Cases ---

# Test 1: Successful Creation
TARGET_IMG1="$BASE_TMP_DIR/SuccessVault.sparseimage"
run_test "Successful Creation" 0 "${STD_INPUT_Y}" --size 1 --output "$TARGET_IMG1"
if [ $? -eq 0 ]; then
    assert_exists "$TARGET_IMG1"
fi
# Cleanup specific file for next test if needed (though base cleanup handles it)
rm -f "$TARGET_IMG1"

# Test 2: Help Flag (-h)
TARGET_IMG2="$BASE_TMP_DIR/ShouldNotExist.sparseimage"
run_test "Help Flag (-h)" 1 "" -h # No input needed, exits before prompt
if [ $? -eq 0 ]; then
    assert_not_exists "$TARGET_IMG2"
fi

# Test 3: Missing --size
TARGET_IMG3="$BASE_TMP_DIR/ShouldNotExist.sparseimage"
run_test "Missing --size Argument" 1 "" --output "$TARGET_IMG3" # No input needed
if [ $? -eq 0 ]; then
    assert_not_exists "$TARGET_IMG3"
fi

# Test 4: Missing --output
run_test "Missing --output Argument" 1 "" --size 1 # No input needed
if [ $? -eq 0 ]; then
    : # No file path to check
fi

# Test 5: Invalid size (non-numeric)
TARGET_IMG5="$BASE_TMP_DIR/ShouldNotExist.sparseimage"
run_test "Invalid Size (non-numeric)" 1 "" --size abc --output "$TARGET_IMG5" # No input
if [ $? -eq 0 ]; then
    assert_not_exists "$TARGET_IMG5"
fi

# Test 6: Invalid size (zero)
TARGET_IMG6="$BASE_TMP_DIR/ShouldNotExist.sparseimage"
run_test "Invalid Size (zero)" 1 "" --size 0 --output "$TARGET_IMG6" # No input
if [ $? -eq 0 ]; then
    assert_not_exists "$TARGET_IMG6"
fi

# Test 7: Output Path Already Exists
TARGET_IMG7="$BASE_TMP_DIR/ExistingVault.sparseimage"
echo "Creating conflicting file..."
touch "$TARGET_IMG7" # Create a file at the target path
run_test "Output Path Already Exists" 1 "" --size 1 --output "$TARGET_IMG7" # No input
if [ $? -eq 0 ]; then
    # Assert the original file still exists (script should have exited before rm)
    assert_exists "$TARGET_IMG7"
fi
rm -f "$TARGET_IMG7" # Clean up the conflicting item

# Test 8: Auto-append .sparseimage Extension
TARGET_IMG8_BASE="$BASE_TMP_DIR/AppendTest"
TARGET_IMG8_FINAL="${TARGET_IMG8_BASE}.sparseimage"
run_test "Auto-append .sparseimage" 0 "${STD_INPUT_Y}" --size 1 --output "$TARGET_IMG8_BASE"
if [ $? -eq 0 ]; then
    assert_exists "$TARGET_IMG8_FINAL"
    assert_not_exists "$TARGET_IMG8_BASE" # Should not exist without extension
fi
rm -f "$TARGET_IMG8_FINAL"

# Test 9: Corrected Output Path Already Exists
TARGET_IMG9_BASE="$BASE_TMP_DIR/CorrectedExists"
TARGET_IMG9_FINAL="${TARGET_IMG9_BASE}.sparseimage"
echo "Creating conflicting corrected file..."
touch "$TARGET_IMG9_FINAL" # Create the file *with* the extension
run_test "Corrected Output Path Exists" 1 "" --size 1 --output "$TARGET_IMG9_BASE" # No input
if [ $? -eq 0 ]; then
     assert_exists "$TARGET_IMG9_FINAL" # Should still be there
fi
rm -f "$TARGET_IMG9_FINAL" # Clean up conflicting item

# Test 10: Password Mismatch
TARGET_IMG10="$BASE_TMP_DIR/PassMismatch.sparseimage"
MISMATCH_INPUT="pass1\npass2\ny" # Different passwords
run_test "Password Mismatch" 1 "${MISMATCH_INPUT}" --size 1 --output "$TARGET_IMG10"
if [ $? -eq 0 ]; then
    assert_not_exists "$TARGET_IMG10"
fi

# Test 11: User Cancellation at Confirmation
TARGET_IMG11="$BASE_TMP_DIR/UserCancel.sparseimage"
run_test "User Cancellation" 0 "${STD_INPUT_N}" --size 1 --output "$TARGET_IMG11"
if [ $? -eq 0 ]; then
    assert_not_exists "$TARGET_IMG11"
fi

# Test 12: Create Output Directory
TARGET_IMG12="$BASE_TMP_DIR/newdir/CreateDirVault.sparseimage"
run_test "Create Output Directory" 0 "${STD_INPUT_Y}" --size 1 --output "$TARGET_IMG12"
if [ $? -eq 0 ]; then
    assert_exists "$TARGET_IMG12"
fi
# Base cleanup will remove newdir

# Test 13: Format Conversion - sparsebundle to sparseimage
TARGET_IMG13_BASE="$BASE_TMP_DIR/ConvertFromSparsebundle.sparsebundle"
TARGET_IMG13_FINAL="${TARGET_IMG13_BASE%.sparsebundle}.sparseimage"
run_test "Format Conversion - sparsebundle to sparseimage" 0 "${STD_INPUT_Y}" --size 1 --output "$TARGET_IMG13_BASE"
if [ $? -eq 0 ]; then
    assert_exists "$TARGET_IMG13_FINAL"
    assert_not_exists "$TARGET_IMG13_BASE" # Should not exist with old extension
fi
rm -f "$TARGET_IMG13_FINAL"

# Test 14: Format Conversion - dmg to sparseimage
TARGET_IMG14_BASE="$BASE_TMP_DIR/ConvertFromDmg.dmg"
TARGET_IMG14_FINAL="${TARGET_IMG14_BASE%.dmg}.sparseimage"
run_test "Format Conversion - dmg to sparseimage" 0 "${STD_INPUT_Y}" --size 1 --output "$TARGET_IMG14_BASE"
if [ $? -eq 0 ]; then
    assert_exists "$TARGET_IMG14_FINAL"
    assert_not_exists "$TARGET_IMG14_BASE" # Should not exist with old extension
fi
rm -f "$TARGET_IMG14_FINAL"

# --- Encryption Verification Tests ---
echo -e "\n--- Starting Encryption Verification Tests ---"

# Test 15: Verify Content is Encrypted
ENCRYPTION_TEST_IMG="$BASE_TMP_DIR/EncryptionTest.sparseimage"
TEST_FILE_CONTENT="This is a test file with unique content for encryption verification."
VOLUME_NAME="EncryptionTest"
TEST_FILE="/Volumes/${VOLUME_NAME}/test_file.txt"

# Create the encrypted image
run_test "Create Encryption Test Image" 0 "${STD_INPUT_Y}" --size 1 --output "$ENCRYPTION_TEST_IMG"
if [ $? -ne 0 ]; then
    echo -e "❌ ${RED}FAIL:${NC} Could not create encryption test image."
    ((FAIL_COUNT++))
else
    assert_exists "$ENCRYPTION_TEST_IMG"
    
    # Mount the image
    echo "Mounting encryption test image..."
    if ! echo "$STD_PASS" | hdiutil attach "$ENCRYPTION_TEST_IMG" -stdinpass; then
        echo -e "❌ ${RED}FAIL:${NC} Could not mount encryption test image."
        ((FAIL_COUNT++))
    else
        echo "Creating test file inside mounted volume..."
        echo "$TEST_FILE_CONTENT" > "$TEST_FILE"
        
        # Verify file was created
        if [ ! -f "$TEST_FILE" ]; then
            echo -e "❌ ${RED}FAIL:${NC} Could not create test file inside mounted volume."
            ((FAIL_COUNT++))
        else
            # Read content to verify it's what we wrote
            local file_content=$(cat "$TEST_FILE")
            if [ "$file_content" != "$TEST_FILE_CONTENT" ]; then
                echo -e "❌ ${RED}FAIL:${NC} Test file content doesn't match what was written."
                ((FAIL_COUNT++))
            else
                echo -e "✔️ ${GREEN}Verified:${NC} Test file was created with correct content."
            fi
            
            # Unmount the image
            echo "Unmounting encryption test image..."
            if ! hdiutil detach "/Volumes/${VOLUME_NAME}"; then
                echo -e "❌ ${RED}FAIL:${NC} Could not unmount encryption test image."
                ((FAIL_COUNT++))
            else
                # Now verify we can't see the content in the unmounted image
                echo "Verifying content is not accessible when unmounted..."
                
                # Attempt to find the content in the raw image file
                if grep -q "$TEST_FILE_CONTENT" "$ENCRYPTION_TEST_IMG"; then
                    echo -e "❌ ${RED}FAIL:${NC} Test file content was found in raw image file! Encryption failed."
                    ((FAIL_COUNT++))
                else
                    echo -e "✔️ ${GREEN}Verified:${NC} Content is not visible in raw image file."
                fi
                
                # Try to mount with wrong password
                echo "Testing mount with incorrect password..."
                if echo "wrongpassword" | hdiutil attach "$ENCRYPTION_TEST_IMG" -stdinpass 2>/dev/null; then
                    echo -e "❌ ${RED}FAIL:${NC} Image mounted with incorrect password!"
                    hdiutil detach "/Volumes/${VOLUME_NAME}" 2>/dev/null || true
                    ((FAIL_COUNT++))
                else
                    echo -e "✔️ ${GREEN}Verified:${NC} Image cannot be mounted with incorrect password."
                fi
                
                # Remount to verify content is still there with correct password
                echo "Remounting with correct password..."
                if ! echo "$STD_PASS" | hdiutil attach "$ENCRYPTION_TEST_IMG" -stdinpass; then
                    echo -e "❌ ${RED}FAIL:${NC} Could not remount image with correct password."
                    ((FAIL_COUNT++))
                else
                    # Verify content is still accessible
                    if [ ! -f "$TEST_FILE" ] || [ "$(cat "$TEST_FILE")" != "$TEST_FILE_CONTENT" ]; then
                        echo -e "❌ ${RED}FAIL:${NC} Test file content not accessible after remount."
                        ((FAIL_COUNT++))
                    else
                        echo -e "✔️ ${GREEN}Verified:${NC} Content is accessible again with correct password."
                    fi
                    
                    # Final detach
                    hdiutil detach "/Volumes/${VOLUME_NAME}" 2>/dev/null || true
                fi
            fi
        fi
    fi
fi

# --- Performance Tests ---
echo -e "\n--- Starting Performance Tests ---"

# Test 16: Measure time for operations on larger volume
PERF_TEST_IMG="$BASE_TMP_DIR/PerformanceTest.sparseimage"
PERF_VOLUME="PerformanceTest"
# Using a moderately large size for CI testing - adjust if needed
PERF_SIZE=2 # Size in GB

# Create the performance test image
run_test "Create Performance Test Image ($PERF_SIZE GB)" 0 "${STD_INPUT_Y}" --size "$PERF_SIZE" --output "$PERF_TEST_IMG"
if [ $? -ne 0 ]; then
    echo -e "❌ ${RED}FAIL:${NC} Could not create performance test image."
    ((FAIL_COUNT++))
else
    assert_exists "$PERF_TEST_IMG"
    
    # Test 16a: Measure attach time
    echo "Testing mount time..."
    if ! time_command "Mount $PERF_SIZE GB Image" bash -c "echo \"$STD_PASS\" | hdiutil attach \"$PERF_TEST_IMG\" -stdinpass"; then
        echo -e "❌ ${RED}FAIL:${NC} Could not mount performance test image."
        ((FAIL_COUNT++))
    else
        # Create some dummy files for write/read tests
        echo "Creating test files for I/O performance..."
        mkdir -p "/Volumes/$PERF_VOLUME/test_data"
        
        # Test 16b: Measure write performance
        echo "Testing write performance..."
        time_command "Write 100MB to Image" dd if=/dev/zero of="/Volumes/$PERF_VOLUME/test_data/test_file_100mb" bs=1m count=100
        
        # Test 16c: Measure read performance
        echo "Testing read performance..."
        time_command "Read 100MB from Image" dd if="/Volumes/$PERF_VOLUME/test_data/test_file_100mb" of=/dev/null bs=1m
        
        # Test 16d: Measure detach time
        echo "Testing detach time..."
        time_command "Detach $PERF_SIZE GB Image" hdiutil detach "/Volumes/$PERF_VOLUME"
    fi
fi

# --- Final Report ---
echo -e "\n--- Test Summary ---"
if [ "$FAIL_COUNT" -eq 0 ]; then
  echo -e "✅ ${GREEN}All ${TEST_COUNT} tests passed!${NC}"
  exit 0
else
  echo -e "❌ ${RED}${FAIL_COUNT} out of ${TEST_COUNT} tests failed.${NC}"
  exit 1
fi 