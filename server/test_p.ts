import { prisma } from './src/services/prisma.service.js';
async function test() {
  const count = await prisma.user.count();
  console.log('Users in DB:', count);
}
test();
