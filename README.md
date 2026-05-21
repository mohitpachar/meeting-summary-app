# AI Meeting Summary App

An AI-powered Meeting Summary Application built using Flutter, FastAPI, Whisper AI, and Gemini AI.

## Features

- 🎙️ Audio Recording
- 🧠 AI-based Speech Transcription
- 📝 Automatic Meeting Summarization
- 🌍 Multi-language Support
- 📅 Meeting Scheduling
- 👥 Team Collaboration
- 🔔 Task & Reminder System
- ☁️ Cloud-based Backend APIs
- 🔐 Secure Authentication

---

# Tech Stack

## Frontend
- Flutter
- Dart

## Backend
- Next.js
- TypeScript
- FastAPI
- Python

## AI & ML
- Faster Whisper
- Hugging Face
- Gemini AI

## Database
- Prisma ORM
- SQLite

---

# Project Architecture

Flutter App
↓
Next.js Backend APIs
↓
FastAPI Transcription Service
↓
Whisper AI + Gemini AI

---

# Folder Structure

meeting_summary_app-master/
→ Flutter Frontend

meeting_summary_backend-master/
→ Next.js Backend

meeting_summary_transcription-master/
→ FastAPI Whisper Transcription Service

---

# Installation

## Clone Repository



Frontend Setup
cd meeting_summary_app-master
flutter pub get
flutter run


Backend Setup
cd meeting_summary_backend-master
npm install
npm run dev


Transcription Service Setup
cd meeting_summary_transcription-master
pip install -r requirements.txt
uvicorn server:app --host 0.0.0.0 --port 8000
