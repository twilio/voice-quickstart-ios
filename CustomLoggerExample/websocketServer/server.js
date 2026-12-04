import { WebSocketServer } from 'ws';
import ngrok from '@ngrok/ngrok';

const port = Number(process.env.PORT) || 8080;

const server = new WebSocketServer({ port });

server.on('connection', (socket) => {
  console.log('Client connected');
  socket.on('message', (line) => console.log(line.toString()));
  socket.on('close', () => console.log('Client disconnected'));
  // Without a listener, a malformed frame from one client would crash the server.
  socket.on('error', (errorw) => console.error(`Client error: ${error.message}`));
});

console.log(`Listening on ws://localhost:${port}`);

if (process.env.NGROK_AUTHTOKEN) {
  try {
    const listener = await ngrok.forward({ addr: port, authtoken_from_env: true });
    const url = listener.url().replace(/^https:/, 'wss:');
    console.log(`Tunnel open. Enter this URL in the app's Log screen:\n  ${url}`);
    process.on('SIGINT', async () => {
      await listener.close();
      process.exit(0);
    });
  } catch (error) {
    console.error(`Could not open the ngrok tunnel: ${error.message}`);
  }
} else {
  console.log('NGROK_AUTHTOKEN is not set, so no tunnel was opened. Set it to get a public wss:// URL.');
}
