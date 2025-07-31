# VibeChat

**VibeChat** is a real-time chat application with a Node.js, Express, Socket.IO backend and Flutter frontend. It supports user authentication, live one-on-one messaging with read and delivery receipts, and persistent message storage in MongoDB.

> ⚠️ _Note: This is a work-in-progress. Currently implemented features include user registration, login with authentication, real-time chat with read and delivery receipts. Other features like group chats, typing indicators, and UI polish are planned for future updates._

---

## Table of Contents

- [Features](#features)
- [Tech Stack](#tech-stack)
- [Getting Started](#getting-started)
- [Usage](#usage)
- [Testing](#testing)
- [Folder Structure](#folder-structure)
- [Contributing](#contributing)
- [License](#license)
- [Contact](#contact)

---

## Features

- User registration and login with JWT-based authentication
- Real-time one-on-one chat using Socket.IO
- Read and delivery receipts for messages
- Messages stored persistently in MongoDB
- Simple Flutter frontend for sending/receiving messages

_Planned: group chats, typing indicators, improved UI, push notifications_

---

## Tech Stack

- **Backend:** Node.js, Express, Socket.IO, MongoDB, Mongoose, Jest (for testing)
- **Frontend:** Flutter, Dart
- **Communication:** WebSockets via Socket.IO

---

## Getting Started

### Prerequisites

- [Node.js](https://nodejs.org/en/download/)
- [MongoDB](https://www.mongodb.com/try/download/community)
- [Flutter SDK](https://flutter.dev/docs/get-started/install)

### Backend Setup

```bash
git clone https://github.com/yourusername/vibechat.git
cd vibechat/backend
npm install
# Configure MongoDB URI if needed
npm start
