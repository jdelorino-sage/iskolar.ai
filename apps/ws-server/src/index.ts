import { Server } from 'socket.io';
import { createServer } from 'http';

const PORT = parseInt(process.env.WS_PORT || '3001', 10);

const httpServer = createServer();
const io = new Server(httpServer, {
  cors: {
    origin: process.env.APP_URL || 'http://localhost:5173',
    credentials: true,
  },
});

// Tutoring namespace for AI chat
const tutoring = io.of('/tutoring');

tutoring.on('connection', (socket) => {
  console.log(`Student connected: ${socket.id}`);

  socket.on('join-session', (data: { conversationId: string; userId: string }) => {
    socket.join(`conversation:${data.conversationId}`);
    console.log(`User ${data.userId} joined conversation ${data.conversationId}`);
  });

  socket.on('send-message', (data: { conversationId: string; content: string }) => {
    // Forward to AI orchestrator and stream response back
    tutoring.to(`conversation:${data.conversationId}`).emit('message-received', {
      role: 'user',
      content: data.content,
      timestamp: new Date().toISOString(),
    });
  });

  socket.on('disconnect', () => {
    console.log(`Student disconnected: ${socket.id}`);
  });
});

httpServer.listen(PORT, () => {
  console.log(`Iskolar WebSocket server running on port ${PORT}`);
});
