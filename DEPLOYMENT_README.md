# Face Recognition App Deployment Guide

## Overview
This app consists of a Flutter mobile/desktop app and a Node.js backend server. The app can run offline on any device connected to the same network as the server.

## Components
1. **Flutter App**: Face recognition login system using Face-API.js for web and Google ML Kit for mobile
2. **Node.js Server**: Express.js API with SQLite database for user management

## Prerequisites
- Node.js installed on the server machine
- Flutter SDK installed
- For mobile: Android SDK (or iOS for Apple devices)
- For desktop: Visual Studio with C++ build tools (Windows)

## Deployment Steps

### 1. Server Setup
```bash
cd server
npm install
npm start
```
The server will run on `http://localhost:3000` by default.

### 2. Update App Configuration
In `lib/login_page.dart`, change the `baseUrl` to your server's IP address:
```dart
const String baseUrl = 'http://YOUR_PC_IP:3000';
```
Find your PC's IP using `ipconfig` (Windows) or `ifconfig` (Linux/Mac).

### 3. Build the App

#### For Android APK:
```bash
flutter build apk --release
```
The APK will be in `build/app/outputs/flutter-apk/app-release.apk`

#### For Windows Desktop:
```bash
flutter build windows
```
The executable will be in `build/windows/runner/Release/`

#### For Web:
```bash
flutter build web
```
The web build will be in `build/web/`. Host this on any web server (e.g., Firebase Hosting, Netlify, or a simple HTTP server).

### 4. Deployment
- Install the APK on mobile devices
- Copy the Windows executable to any Windows machine
- Host the web build on a web server
- Run the server on a PC accessible to the devices
- Ensure all devices are on the same network

## Usage
1. Start the server on your PC
2. Run the app on mobile/desktop
3. Register new users by entering name and looking at camera
4. Login by looking at camera - face will be recognized

## Offline Operation
- Server stores data locally in SQLite database
- No internet required after initial setup
- Works on local network only

## Troubleshooting
- If connection fails, check server IP and port
- Ensure firewall allows connections on port 3000
- For mobile, ensure camera permissions are granted
