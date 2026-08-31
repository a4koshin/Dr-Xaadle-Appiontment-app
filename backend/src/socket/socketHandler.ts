import { Server, Socket } from "socket.io";
import {
  authenticateSocketToken,
  tokenFromHandshake,
} from "../lib/socketAuth";
import { userRoom } from "./roomUtils";

export const initSocket = (io: Server): void => {
  io.use(async (socket, next) => {
    try {
      const user = await authenticateSocketToken(tokenFromHandshake(socket));
      socket.data.userId = user.id;
      socket.data.role = user.role;
      next();
    } catch (error: unknown) {
      const message =
        error instanceof Error ? error.message : "Unauthorized.";
      next(new Error(message));
    }
  });

  io.on("connection", (socket: Socket) => {
    const userId = socket.data.userId as string;
    socket.join(userRoom(userId));

    socket.on("join-user-room", () => {
      socket.join(userRoom(userId));
    });

    socket.on("join", () => {
      socket.join(userRoom(userId));
    });

    socket.on("disconnect", () => {
      console.log(`[Socket] ${socket.id} disconnected`);
    });
  });
};
