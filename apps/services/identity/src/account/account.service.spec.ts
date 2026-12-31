import { hash } from '@node-rs/argon2';
import type { PrismaService } from '../prisma/prisma.service';
import { AccountService } from './account.service';
import { PASSWORD_HASH_OPTIONS, PasswordHasher } from './password-hasher';

const hasher = new PasswordHasher();
const findUnique = jest.fn();
const updateMany = jest.fn();
const prisma = {
  account: { findUnique },
  accountPassword: { updateMany },
} as unknown as PrismaService;
const accounts = new AccountService(prisma, hasher);

beforeEach(() => {
  findUnique.mockReset();
  updateMany.mockReset();
});

describe('AccountService.signIn', () => {
  const chosenAt = new Date('2026-12-01');
  const withPassword = async (password: string, options = {}) => ({
    id: 'account-1',
    password: {
      hash: await hash(password, { ...PASSWORD_HASH_OPTIONS, ...options }),
      updatedAt: chosenAt,
    },
  });

  it('returns the account id for the right password', async () => {
    findUnique.mockResolvedValue(await withPassword('correct horse'));

    expect(await accounts.signIn('dev@fitadel.local', 'correct horse')).toBe(
      'account-1',
    );
    expect(updateMany).not.toHaveBeenCalled();
  });

  it('looks the email up normalized', async () => {
    findUnique.mockResolvedValue(null);

    await accounts.signIn('  Dev@Fitadel.LOCAL ', 'x');

    expect(findUnique).toHaveBeenCalledWith(
      expect.objectContaining({ where: { email: 'dev@fitadel.local' } }),
    );
  });

  it('fails the same way for a wrong password, an unknown email and no password', async () => {
    findUnique.mockResolvedValueOnce(await withPassword('correct horse'));
    expect(await accounts.signIn('a@b.c', 'wrong')).toBeUndefined();

    findUnique.mockResolvedValueOnce(null);
    expect(await accounts.signIn('nobody@b.c', 'wrong')).toBeUndefined();

    // Signs in with Google only (Step 5): an account without a password
    findUnique.mockResolvedValueOnce({ id: 'account-2', password: null });
    expect(await accounts.signIn('google@b.c', 'anything')).toBeUndefined();
  });

  it('upgrades a hash made with outdated parameters', async () => {
    const account = await withPassword('correct horse', {
      memoryCost: 4096,
      timeCost: 1,
    });
    findUnique.mockResolvedValue(account);

    expect(await accounts.signIn('a@b.c', 'correct horse')).toBe('account-1');

    expect(updateMany).toHaveBeenCalledWith({
      // Only this hash: never one of a new password that came meanwhile
      where: { accountId: 'account-1', hash: account.password.hash },
      data: {
        hash: expect.stringMatching(/^\$argon2id\$v=19\$m=19456,t=2,p=1\$/),
        // The person chose no new password
        updatedAt: chosenAt,
      },
    });
  });

  it('never upgrades on a wrong password', async () => {
    findUnique.mockResolvedValue(
      await withPassword('correct horse', { memoryCost: 4096, timeCost: 1 }),
    );

    expect(await accounts.signIn('a@b.c', 'wrong')).toBeUndefined();
    expect(updateMany).not.toHaveBeenCalled();
  });
});
