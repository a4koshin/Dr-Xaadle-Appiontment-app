import dotenv from "dotenv";
import http from "http";
import { Server } from "socket.io";
import app from "./app";
import { initIO } from "./config/socket";
import { initSocket } from "./socket/socketHandler";
import { initCallSocket } from "./socket/callSocketHandler";
import { initChatSocket } from "./socket/chatHandler";
import { startReminderJobs } from "./jobs/reminderJob";
import { startWaitlistExpiryJob } from "./jobs/waitlistExpiryJob";

dotenv.config();

const PORT = process.env.PORT || 4000;

const server = http.createServer(app);

const io = new Server(server, {
  cors: {
    origin: "*",
    methods: ["GET", "POST"],
  },
});

initIO(io);
initSocket(io);
initCallSocket(io);
initChatSocket(io);

server.listen(PORT, () => {
  console.log(`Server running on port ${PORT}`);
  startReminderJobs();
  startWaitlistExpiryJob();
  console.log("Reminder jobs started.");
});
