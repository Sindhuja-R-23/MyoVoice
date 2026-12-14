\# VocalSense AI

\## Day 2 – Utterance Detection and RAW EMG Capture



\*\*Project:\*\* VocalSense AI (formerly MyoVoice)  

\*\*Development Phase:\*\* Day 2  

\*\*Platform:\*\* ESP32  

\*\*Status:\*\* Software implementation completed; hardware validation pending.



\---



\## 1. Day 2 Objective



The primary objective of Day 2 was to develop an utterance detection mechanism and integrate it with RAW EMG signal capture.



The system is designed to identify when an utterance begins, continuously capture the corresponding RAW EMG signal, identify when the utterance ends, and store the captured segment for further processing and analysis.



\## 2. Implementation Completed



\### 2.1 Four-State Utterance Detection



Implemented a four-state finite state machine:



| State | Function |

|---|---|

| IDLE | Waits for EMG activity to cross the activation threshold. |

| CANDIDATE | Confirms whether the detected activity persists for the required duration. |

| ACTIVE | Tracks the utterance and monitors its completion conditions. |

| REFRACTORY | Prevents immediate retriggering after an utterance is completed. |



\### 2.2 Activation and Release Thresholds



Implemented separate ENV activation and release thresholds.



\- Activation threshold identifies potential utterance activity.

\- Release threshold provides hysteresis to tolerate small signal variations.

\- Activation confirmation duration helps reject short signal fluctuations.

\- Threshold validation prevents invalid detector configurations.



Actual threshold values still require sensor calibration.



\### 2.3 Utterance Completion



Implemented two completion conditions:



\*\*Quiet-period completion\*\*

\- Monitors the absence of sufficient EMG activity.

\- Completes an utterance after the configured quiet duration.



\*\*Maximum-duration protection\*\*

\- Prevents an utterance from remaining active indefinitely.

\- Forces completion when the configured maximum duration is reached.



\### 2.4 RAW EMG Capture



Implemented RAW EMG segment storage with:



\- Pre-trigger buffering.

\- 100 pre-trigger samples.

\- Continuous RAW EMG sample storage.

\- Sample index tracking.

\- Microsecond timestamp tracking.

\- Segment completion and retrieval.

\- Segment release and abort handling.

\- Buffer overflow protection.



\### 2.5 Detector and Capture Integration



Connected the utterance detector with the EMG capture workflow.



The intended sequence is:



1\. Continuously acquire EMG samples.

2\. Monitor ENV values for potential utterance activity.

3\. Confirm activation.

4\. Retrieve the detected onset information.

5\. Begin RAW EMG segment capture, including pre-trigger samples.

6\. Continue capturing RAW samples.

7\. Detect utterance completion.

8\. Mark the captured segment as ready.

9\. Make the segment available for logging and further processing.



\### 2.6 Code Corrections



The following corrections were incorporated into the detector implementation:



\- Added validation for zero release thresholds.

\- Corrected refractory-state activity handling.

\- Aligned the detector completion boundary with the RAW capture completion workflow.

\- Preserved the existing detector event, reset, and abort interfaces.



\### 2.7 Compilation



The complete ESP32 project was successfully compiled after integrating the updated detector implementation.



This confirms compilation success but does not establish hardware-level functionality.



\---



\## 3. Current System Architecture



The Day 2 implementation consists of the following functional components:



| Component | Responsibility |

|---|---|

| EMG Acquisition | Reads RAW, ENV, and throat sensor values. |

| Utterance Detector | Identifies utterance start and completion. |

| Pre-trigger Buffer | Preserves samples collected before confirmed activation. |

| RAW Segment Capture | Stores the RAW EMG samples belonging to an utterance. |

| Sample Tracking | Maintains sample indices and timestamps. |

| Logger | Retrieves and reports captured segment information. |



\---



\## 4. Testing Status



The software has been compiled successfully. However, complete hardware validation has not yet been performed.



The following tests remain pending:



| Test | Purpose | Status |

|---|---|---|

| Idle EMG test | Observe sensor activity during rest. | Pending |

| Utterance detection | Verify activation and completion. | Pending |

| Repeated-word test | Check consecutive utterance detection. | Pending |

| Quiet-rest test | Check unwanted false triggers. | Pending |

| Swallowing test | Evaluate unwanted activations. | Pending |

| Jaw-movement test | Evaluate unwanted activations. | Pending |

| Timestamp verification | Compare timestamps with captured samples. | Pending |

| Sample-index verification | Verify segment boundaries and continuity. | Pending |

| Buffer integrity | Check segment storage and overflow handling. | Pending |



\---



\## 5. Remaining Work



1\. Calibrate ENV activation and release thresholds using actual sensor readings.

2\. Perform hardware-based utterance detection tests.

3\. Verify pre-trigger sample preservation.

4\. Validate RAW EMG segment boundaries.

5\. Evaluate false triggers during rest and unrelated movements.

6\. Verify sample-index continuity and timestamp accuracy.

7\. Record experimental observations and test results.



\---



\## 6. Day 2 Progress Summary



The Day 2 software implementation establishes the initial utterance detection and RAW EMG segmentation pipeline.



The four-state detector, activation and release logic, quiet-period completion, maximum-duration protection, pre-trigger buffering, RAW EMG segment storage, and sample tracking have been implemented.



The complete ESP32 project has compiled successfully.



\*\*Current achievement:\*\* Software implementation and compilation completed.



\*\*Pending achievement:\*\* Sensor calibration, hardware validation, functional testing, and experimental documentation.



\*\*Overall status:\*\* Day 2 software implementation completed; hardware verification remains in progress.

