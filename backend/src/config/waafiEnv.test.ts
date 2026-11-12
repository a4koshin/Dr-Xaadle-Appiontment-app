import { afterEach, describe, expect, it, vi } from 'vitest';

describe('Waafi env loading', () => {
  afterEach(() => {
    vi.unstubAllEnvs();
    vi.resetModules();
  });

  it('marks direct API configured only when all three credentials are present', async () => {
    vi.stubEnv('WAAFI_MERCHANT_UID', 'M-EXAMPLE');
    vi.stubEnv('WAAFI_API_USER_ID', 'U-EXAMPLE');
    vi.stubEnv('WAAFI_API_KEY', 'K-EXAMPLE-NOT-REAL');
    vi.stubEnv('WAAFI_API_URL', 'https://api.waafipay.net/asm');
    vi.stubEnv('WAAFI_CURRENCY', 'USD');
    vi.stubEnv('WAAFI_ALLOW_DEV_SIMULATION', 'true');
    vi.stubEnv('NODE_ENV', 'development');

    const mod = await import('./env');
    expect(mod.isWaafiDirectApiConfigured()).toBe(true);
    // Real credentials disable local auto-approval even if the flag is true.
    expect(mod.allowDevPaymentSimulation()).toBe(false);
    expect(mod.env.WAAFI_API_URL).toContain('waafipay');
    expect(mod.env.WAAFI_CURRENCY).toBe('USD');
  });

  it('does not treat partial credentials as configured', async () => {
    vi.stubEnv('WAAFI_MERCHANT_UID', 'M-EXAMPLE');
    vi.stubEnv('WAAFI_API_USER_ID', '');
    vi.stubEnv('WAAFI_API_KEY', 'K-EXAMPLE-NOT-REAL');
    vi.stubEnv('NODE_ENV', 'development');
    vi.stubEnv('WAAFI_ALLOW_DEV_SIMULATION', 'false');

    const mod = await import('./env');
    expect(mod.isWaafiDirectApiConfigured()).toBe(false);
  });

  it('requires webhook secret in production assert', async () => {
    vi.stubEnv('NODE_ENV', 'production');
    vi.stubEnv('JWT_SECRET', 'strong-jwt-secret-value');
    vi.stubEnv('JWT_REFRESH_SECRET', 'strong-refresh-secret-value');
    vi.stubEnv('WAAFI_MERCHANT_UID', 'M-EXAMPLE');
    vi.stubEnv('WAAFI_API_USER_ID', 'U-EXAMPLE');
    vi.stubEnv('WAAFI_API_KEY', 'K-EXAMPLE-NOT-REAL');
    vi.stubEnv('WAAFI_WEBHOOK_SECRET', '');

    const mod = await import('./env');
    expect(() => mod.assertProductionSecrets()).toThrow(/WAAFI_WEBHOOK_SECRET/);
  });
});
