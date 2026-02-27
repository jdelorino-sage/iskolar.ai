import Fastify from 'fastify';
import cors from '@fastify/cors';
import { healthRoutes } from './routes/health.js';

const PORT = parseInt(process.env.PORT || '3000', 10);
const HOST = process.env.HOST || '0.0.0.0';

async function main() {
  const app = Fastify({
    logger: {
      level: process.env.LOG_LEVEL || 'info',
    },
  });

  // Plugins
  await app.register(cors, {
    origin: process.env.APP_URL || 'http://localhost:5173',
    credentials: true,
  });

  // Routes
  await app.register(healthRoutes);

  // Start
  try {
    await app.listen({ port: PORT, host: HOST });
    app.log.info(`Iskolar API running at http://${HOST}:${PORT}`);
  } catch (err) {
    app.log.error(err);
    process.exit(1);
  }
}

main();
