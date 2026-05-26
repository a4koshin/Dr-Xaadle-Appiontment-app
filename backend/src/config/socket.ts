import { Server } from 'socket.io';

let io: Server | null = null;

export const initIO = (instance: Server): void => {
  io = instance;
};

export const getIO = (): Server => {
  if (!io) throw new Error('Socket.io not initialized. Call initIO first.');
  return io;
};
