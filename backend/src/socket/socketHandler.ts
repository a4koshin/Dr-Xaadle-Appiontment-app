import { Server, Socket } from 'socket.io';

export const initSocket = (io: Server): void => {
  io.on('connection', (socket: Socket) => {
    socket.on('join', ({ userId }: { userId: string }) => {
      socket.join(userId);
      console.log(`[Socket] ${socket.id} joined room: ${userId}`);
    });

    socket.on('disconnect', () => {
      console.log(`[Socket] ${socket.id} disconnected`);
    });
  });
};
