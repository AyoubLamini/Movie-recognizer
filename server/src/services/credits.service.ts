import { prisma } from './prisma.service.js';

export class CreditsService {
  /**
   * Deducts credits atomically using a Prisma transaction.
   * Throws an error if insufficient credits.
   */
  static async deduct(userId: string, cost: number, description: string): Promise<void> {
    await prisma.$transaction(async (tx) => {
      // 1. Fetch current user balance
      const user = await tx.user.findUnique({
        where: { id: userId },
        select: { credits: true },
      });

      if (!user) {
        throw new Error('User not found');
      }

      if (user.credits < cost) {
        const err = new Error('Insufficient credits');
        err.name = 'InsufficientCredits';
        throw err;
      }

      // 2. Decrement credits atomically
      await tx.user.update({
        where: { id: userId },
        data: { credits: { decrement: cost } },
      });

      // 3. Create transaction record
      await tx.transaction.create({
        data: {
          userId,
          amount: -cost,
          type: 'USAGE',
          description,
        },
      });
    });
  }

  /**
   * Refunds credits automatically using a Prisma transaction.
   */
  static async refund(userId: string, cost: number, description: string): Promise<void> {
    await prisma.$transaction(async (tx) => {
      // 1. Increment credits atomically
      await tx.user.update({
        where: { id: userId },
        data: { credits: { increment: cost } },
      });

      // 2. Create refund transaction record
      await tx.transaction.create({
        data: {
          userId,
          amount: cost,
          type: 'REFUND',
          description,
        },
      });
    });
  }
}
