# MyoVoice – Day 1 Test Report

**Test date:** 11 December 2026  
**Purpose:** Record the Day 1 EMG acquisition tests performed under three operating conditions.

## Test overview

Three 60-second EMG capture runs were provided: idle operation, repeated Wi-Fi `/sensors` requests, and audio playback. The recordings and their recorder-generated status files are retained in the corresponding test folders.

## Results

| Test | Operating condition | Recorded rows | Recorder-estimated rate | Missing sample indices | Additional observation |
|---|---|---:|---:|---:|---|
| Test 1 | Idle EMG capture | 59,996 | 1,000.01 samples/s | 0 | No missing indices reported by recorder. |
| Test 2 | EMG capture with Wi-Fi `/sensors` requests | 59,987 | 1,000.01 samples/s | 0 | One HTTP request timeout was observed. |
| Test 3 | EMG capture during audio playback | 59,990 | 999.99 samples/s | 1 | One missing sample index was reported. |

## Test files

- `Test_01_Idle_EMG/` – idle capture CSV and status file.
- `Test_02_EMG_with_WiFi_Sensors/` – capture CSV, status file, and available Wi-Fi request log.
- `Test_03_EMG_During_Audio_Playback/` – capture CSV and status file.
- `Documentation/MyoVoice_EMG_Three_Recording_Tests_11-Dec-2026.docx` – original detailed test notes.

## Measurements still required

The supplied recorder status files report estimated effective sample rate and missing sample indices. They do **not** provide all measurements requested for the follow-up review. The following must be measured or retrieved from the same firmware build before sending the final evidence to the supervisor:

| Required measurement | Day 1 evidence available? | Note |
|---|---|---|
| Measured sample rate | Partially | Recorder-estimated rates are listed above; confirm using the agreed firmware trace method. |
| Longest gap between samples | Not included | Calculate from sample timestamps in each CSV. |
| Firmware trace-drop count | Not included | Retrieve from `/diagnostics` or serial diagnostics for each run. |
| Arduino-ESP32 core version | Not included | Record the installed core version used for this firmware build. |

**Important limitation:** The recorder status files explicitly note that the Python recorder cannot count samples dropped before its logger queue. Sample-index gaps and firmware queue/trace-drop counters must therefore be checked separately.

## Day 1 conclusion

All three 60-second capture runs completed. The recorder estimated approximately 1,000 samples per second in all three conditions. No missing sample indices were reported in the idle and Wi-Fi tests; the Wi-Fi test included one HTTP timeout. The audio-playback test reported one missing sample index. These observations are preserved as recorded and should not be represented as proof that every capture path was loss-free. Longest-gap values, firmware trace-drop counts, and the Arduino-ESP32 core version remain to be added.
