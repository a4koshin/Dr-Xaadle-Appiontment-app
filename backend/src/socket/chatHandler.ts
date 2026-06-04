import { Server, Socket } from 'socket.io';

export const initChatSocket = (io: Server): void => {
  const chat = io.of('/chat');

  chat.on('connection', (socket: Socket) => {
    socket.on('join-room', ({ appointmentId }: { appointmentId: string }) => {
      if (!appointmentId) return;
      const room = `appointment:${appointmentId}`;
      socket.join(room);
      console.log(`[Chat] ${socket.id} joined ${room}`);
    });

    socket.on(
      'send-message',
      ({
        appointmentId,
        senderId,
        message,
      }: {
        appointmentId: string;
        senderId: string;
        message: string;
      }) => {
        if (!appointmentId || !senderId || !message?.trim()) return;

        chat.to(`appointment:${appointmentId}`).emit('new-message', {
          senderId,
          message: message.trim(),
          timestamp: new Date().toISOString(),
        });
      },
    );

    socket.on('disconnect', () => {
      console.log(`[Chat] ${socket.id} disconnected`);
    });
  });
};
