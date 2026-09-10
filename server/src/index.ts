import Fastify, { FastifyError, FastifyRequest, FastifyReply } from 'fastify';
import cors from '@fastify/cors';
import multipart from '@fastify/multipart';
import { env } from './config/env.js';
import { recognizeRoutes } from './routes/recognize.routes.js';
import { authRoutes } from './routes/auth.routes.js';
import { watchlistRoutes } from './routes/watchlist.routes.js';
import fastifyJwt from '@fastify/jwt';

declare module 'fastify' {
  interface FastifyInstance {
    authenticate: (request: FastifyRequest, reply: FastifyReply) => Promise<void>;
  }
}

async function bootstrap() {
  const fastify = Fastify({
    logger: true,
  });

  fastify.decorate('authenticate', async function (request, reply) {
    try {
      await request.jwtVerify();
    } catch (err) {
      reply.send(err);
    }
  });

  // Enable CORS for Flutter web / mobile / desktop
  await fastify.register(cors, {
    origin: true,
    methods: ['GET', 'POST', 'PUT', 'DELETE', 'OPTIONS'],
  });

  // Enable multipart/form-data for file uploads (max 50MB)
  await fastify.register(multipart, {
    limits: {
      fileSize: 50 * 1024 * 1024, // 50MB
      files: 1,
    },
  });

  // Register API routes
  await fastify.register(fastifyJwt, { secret: env.JWT_SECRET });
  await fastify.register(authRoutes, { prefix: '/api' });
  await fastify.register(recognizeRoutes, { prefix: '/api' });
  await fastify.register(watchlistRoutes, { prefix: '/api' });

  // Global error handler
  fastify.setErrorHandler((error: FastifyError, _request, reply) => {
    fastify.log.error(error);
    const statusCode = error.statusCode || 500;
    reply.status(statusCode).send({
      success: false,
      error: error.message || 'Internal Server Error',
    });
  });

  try {
    const address = await fastify.listen({ port: env.PORT, host: env.HOST });
    fastify.log.info(`🚀 Movie Recognition Server running at ${address}`);
    fastify.log.info(`📡 Health check: ${address}/api/health`);
  } catch (err) {
    fastify.log.error(err);
    process.exit(1);
  }
}

bootstrap();
