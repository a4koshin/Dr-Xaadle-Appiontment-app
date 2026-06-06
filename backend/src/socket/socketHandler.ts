import { Server, Socket } from "socket.io";
import { userRoom } from "./roomUtils";

const joinUserRoom = (socket: Socket, userId: string): void => {
  if (!userId) return;
  socket.join(userRoom(userId));
  socket.data.userId = userId;
  console.log(`[Socket] ${socket.id} joined room: ${userRoom(userId)}`);
};

export const initSocket = (io: Server): void => {
  io.on("connection", (socket: Socket) => {
    socket.on("join-user-room", (data: { userId?: string }) => {
      const userId = data?.userId;
      if (!userId) return;
      socket.join(userRoom(userId));
      socket.data.userId = userId;
      console.log(`User ${userId} joined room user:${userId}`);
    });

    // Legacy event — same room format as join-user-room
    socket.on("join", ({ userId }: { userId: string }) => {
      joinUserRoom(socket, userId);
    });

    socket.on("disconnect", () => {
      console.log(`[Socket] ${socket.id} disconnected`);
    });
  });
};
