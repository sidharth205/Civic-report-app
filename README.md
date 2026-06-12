# Civic Report App

A Flutter mobile application for citizens to report civic issues using photo capture, location data, AI-assisted report description, and backend issue tracking.

## Overview

This repository contains a Flutter app that allows a user to:

- choose a role from the home screen (`Citizen` or `Supervisor`)
- open a citizen dashboard with action cards and city impact statistics
- capture a photo of a civic issue using the device camera
- automatically gather GPS location data
- detect jurisdiction using a backend service
- generate an issue description using the Gemini API
- submit the issue to a backend API
- view previously reported issues in the `My Reports` screen

> Note: The supervisor dashboard is currently a placeholder screen.

## Features

- role-based landing screen
- citizen dashboard with trending issues and quick actions
- camera capture flow with permission handling
- image optimization for AI processing
- AI-powered issue description generation
- location + jurisdiction display
- issue submission to a backend service
- report listing via backend API

## Requirements

- Flutter SDK 3.x or newer
- Dart SDK matching Flutter
- Android Studio / Xcode / Visual Studio for target platforms
- A physical device or emulator with camera support for reporting
- Network access to the backend API service

## Dependencies

The app uses these main packages:

- `flutter` SDK
- `go_router` for navigation
- `camera` for capturing photos
- `geolocator` for GPS location
- `http` for REST API calls
- `path_provider` and `path` for local file storage
- `image` for image resizing and optimization
- `flutter_map` and `latlong2` for future map support
- `intl` for date formatting

## Setup and Installation

1. Install Flutter

   - Follow the official guide: https://flutter.dev/docs/get-started/install
   - Verify your environment with:

     ```bash
     flutter doctor
     ```

2. Clone the repository

   ```bash
   git clone https://github.com/your-organization/civic_report_app.git
   cd civic_report_app
   ```

3. Install package dependencies

   ```bash
   flutter pub get
   ```

4. Configure backend and AI keys

   The app currently uses hard-coded constants in several Dart files. Replace the placeholder values before running the app.

   - `lib/image_processing_screen.dart`
     - `kGeminiApiKey` — set this to your Google Gemini API key
     - `kBackendUrl` — set this to your backend base URL
   - `lib/my_issues_screen.dart`
     - `kBackendUrl`
   - `lib/api_service.dart`
     - `kBackendUrl`

   Example values:

   ```dart
   const String kGeminiApiKey = 'YOUR_GEMINI_API_KEY';
   const String kBackendUrl = 'https://<your-backend-host>';
   ```

5. Run the app

   - To run on Android emulator or device:

     ```bash
     flutter run
     ```

   - To run on iOS device or simulator:

     ```bash
     flutter run
     ```

   The same command auto-selects a connected device or simulator.

6. Grant permissions

   When the app launches, it will request:

   - camera permission
   - location permission

   Grant both permissions to enable issue reporting.

## Platform Notes

### Android

- Make sure the Android SDK and device/emulator are available.
- The app requires camera and location permissions.

### iOS

- Open `ios/Runner.xcworkspace` in Xcode if additional configuration is needed.
- Add `NSCameraUsageDescription` and `NSLocationWhenInUseUsageDescription` to `Info.plist` if missing.

### Web / Desktop

- The app is designed for mobile devices and expects camera access. Web and desktop may not support the full camera and location flow.

## App Screens and Workflow

### Home Screen

- Choose between `Citizen` and `Supervisor`.
- Citizen path is fully implemented.
- Supervisor is a placeholder.

### Citizen Dashboard

- See city impact stats and trending issue cards.
- Access quick actions:
  - `Report Issue`
  - `My Reports`
  - `Community` (currently placeholder)

### Report Issue Flow

1. The app requests camera and location permissions.
2. The camera preview appears.
3. Capture an image of a civic issue.
4. The image is saved locally and passed to the processing screen.
5. The app reads location data and optionally detects jurisdiction from the backend.
6. The user selects an issue category and enters title and description.
7. The user may tap the AI button to auto-generate a description from the image.
8. Confirm and submit the report.
9. The app sends a POST request to the backend at `/api/issues`.

### My Reports

- Loads issue reports from the backend endpoint `/api/issues`.
- Displays a list of reported issues.
- Tap an issue to view details, status, jurisdiction, and creation time.

## Backend API Requirements

This app expects a backend service with the following endpoints:

- `POST /api/detect-jurisdiction`
  - Request payload: `{ latitude, longitude }`
  - Response should include `success` and `jurisdiction`

- `POST /api/issues`
  - Request payload includes `category`, `title`, `description`, `latitude`, `longitude`, and `jurisdiction`
  - Expected success status: `201`

- `GET /api/issues`
  - Returns a JSON object containing an `issues` list

- `GET /api/health`
  - Optional health check endpoint used by `ApiService`

If no backend is available, image processing, jurisdiction detection, issue submission, and report listing will fail.

## Configuration Checklist

- [ ] Replace `kGeminiApiKey` with a valid Gemini API key.
- [ ] Replace `kBackendUrl` with a working backend URL.
- [ ] Ensure the backend supports `/api/issues` and `/api/detect-jurisdiction`.
- [ ] Grant device permissions for camera and location.

## Troubleshooting

- `Camera permission denied` — enable camera access in device settings.
- `Location permission denied` — enable location access in device settings.
- `Submission failed` — verify backend URL and API availability.
- `AI description failed` — check the Gemini API key and network connectivity.
- `Backend service error` — confirm that the backend returns correct HTTP status codes.

## Project Structure

- `lib/main.dart` — app entry point and route configuration
- `lib/home_screen.dart` — initial role selection
- `lib/citizen_dashboard.dart` — dashboard for citizens
- `lib/camera_screen.dart` — camera capture flow
- `lib/image_processing_screen.dart` — image processing, location, AI, and submission
- `lib/my_issues_screen.dart` — list of submitted issues
- `lib/api_service.dart` — reusable backend service helper
- `pubspec.yaml` — dependency management

## Future Improvements

- implement the Supervisor dashboard
- add real map view support using `flutter_map`
- move API keys and backend URLs to secure configuration
- add authentication and user accounts
- polish backend error handling and retry logic

