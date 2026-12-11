# ICA15 - API-to-Cloud Trivia Showdown

Student: Rob Han  
Course: CSC 4360 - Mobile App Development

## Project Overview

This Flutter application retrieves five easy general knowledge questions from the Open Trivia Database API. It displays multiple-choice questions, provides immediate answer feedback, calculates the final score, and simulates score submission.

## Features

- Live REST API request
- HTTP status and API response code validation
- JSON parsing and HTML entity decoding
- Shuffled answer choices
- Loading and error states
- Correct and incorrect answer feedback
- Duplicate answer prevention
- Final score and percentage
- Score sync simulation
- Replay and network recovery

## How to Run

1. Install Flutter.
2. Open the project folder.
3. Run `flutter pub get`.
4. Start an Android emulator.
5. Run `flutter run`.

## API and Score Submission

The application uses an HTTP GET request to retrieve five questions from Open Trivia Database.

HTTP status 200 indicates a successful HTTP response, while API response code 0 indicates that the trivia service returned questions successfully. The application also validates the question data before displaying it.

The score submission is a classroom simulation. No actual backend request is sent, and no score is stored remotely.

## Critical Thinking

### Question 1

If connectivity drops after the questions have already loaded, the player should be allowed to finish the current round because the questions and answers are already stored in memory. Answer selection, feedback, and score calculation do not require an internet connection.

However, requesting another round requires internet access. If that request fails, the application displays an error message and a Retry button. This approach allows users to continue playing without unnecessary interruptions while providing clear feedback when network access is required.

### Question 2

I would save the player's previous scores locally so that users could track their performance over time. This would allow them to review their progress even without an internet connection.

However, local storage would only contain information saved on that device. It would not automatically synchronize scores between different users or devices. A shared leaderboard would require a real backend that receives, stores, and retrieves scores from multiple players.

Local score history is a proposed improvement and is not implemented in this version.

## Testing

The application was tested on an Android emulator. Testing covered question retrieval, answer feedback, final score, simulated score submission, replay, loading, network failure, and retry after reconnecting.

Flutter analyze reported no issues.

## AI Assistance

ChatGPT was used to assist with testing guidance, arranging the evidences, flutter commands, github commands, and documentation.