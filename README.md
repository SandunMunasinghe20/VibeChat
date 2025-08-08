# VibeChat

**VibeChat** is a real-time chat application with a Node.js, Express, Socket.IO backend and Flutter frontend. It supports user authentication, live one-on-one messaging with read and delivery receipts, message editing/deletion, and persistent message storage in MongoDB.

> ⚠️ _Note: This project is a work-in-progress with core chat features implemented. More enhancements are planned._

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

- ✅ User registration and login with JWT-based authentication
- ✅ Real-time one-on-one chat using Socket.IO
- ✅ Read and delivery receipts for messages
- ✅ Edit and delete individual messages
- ✅ Delete entire chat history
- ✅ Persistent message storage in MongoDB
- ✅ Simple Flutter frontend for sending/receiving messages

**Planned:**
- Group chats
- Typing indicators
- Push notifications
- Better UI polish and animations

---

## Tech Stack

- **Backend:** Node.js, Express, Socket.IO, MongoDB, Mongoose, Jest  
- **Frontend:** Flutter, Dart  
- **Communication:** WebSockets via Socket.IO  
- **API Testing:** Postman  

---

## Getting Started

### Prerequisites

- [Node.js](https://nodejs.org/en/download/)
- [MongoDB](https://www.mongodb.com/try/download/community)
- [Flutter SDK](https://flutter.dev/docs/get-started/install)

---

## Backend Setup

```bash
# Clone the repo
git clone https://github.com/SandunMunasinghe20/vibechat.git

# Navigate to backend folder
cd vibechat/backend

# Install dependencies
npm install

# Configure MongoDB URI in .env file if needed
# Example: MONGO_URI=mongodb://localhost:27017/vibechat

# Start the server
npm start
```
## Usage

- Run the backend server (`npm start`) to start the API and Socket.IO server.
- Run the Flutter frontend on your emulator or device.
- Register or login a user.
- Start chatting in real-time with read and delivery receipts.
- Edit or delete messages as needed.
- Delete entire chat histories from the chat screen.

---

## Testing

- **API Testing:** Postman  
- **Unit & Integration Testing:** Jest  

## Folder Structure
```bash
vibechat/
│
├── backend/             # Node.js backend API and Socket.IO server
│   ├── controllers/
│   ├── models/
│   ├── routes/
│   ├── tests/
│   ├── app.js
│   └── ...
│
├── frontend/            # Flutter app source code
│   ├── lib/
│   ├── assets/
│   ├── pubspec.yaml
│   └── ...
│
└── README.md
```
## Contributing

This project is currently maintained and developed solely by me. Contributions from others are not accepted at this time.

## License

This project is personal and not for public use.


## Contact

- Developer: Sandun Munasinghe
- GitHub: github.com/SandunMunasinghe20
- Email: msandunlakshan2001@gmail.com
