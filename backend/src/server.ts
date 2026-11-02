import dotenv from "dotenv";
import http from "http";
import { Server } from "socket.io";
import app from "./app";
import { assertProductionSecrets } from "./config/env";
import { initIO } from "./config/socket";
import { initSocket } from "./socket/socketHandler";
import { initCallSocket } from "./socket/callSocketHandler";
import { initChatSocket } from "./socket/chatHandler";
import { initAudioCallSocket } from "./socket/audioCallHandler";
import { startReminderJobs } from "./jobs/reminderJob";
import { startWaitlistExpiryJob } from "./jobs/waitlistExpiryJob";
import { startReservationExpiryJob } from "./jobs/reservationExpiryJob";

dotenv.config();
assertProductionSecrets();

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
initAudioCallSocket(io);

server.listen(PORT, () => {
  console.log(`Server running on port ${PORT}`);
  startReminderJobs();
  startWaitlistExpiryJob();
  startReservationExpiryJob();
  console.log("Reminder and reservation expiry jobs started.");
});
