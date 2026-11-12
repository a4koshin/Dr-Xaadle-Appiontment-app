import { createHmac } from 'crypto';
import { beforeEach, describe, expect, it, vi } from 'vitest';

const envState = vi.hoisted(() => ({
  WAAFI_MERCHANT_UID: 'M-TEST',
  WAAFI_API_USER_ID: 'U-TEST',
  WAAFI_API_KEY: 'K-TEST-KEY',
  WAAFI_API_URL: 'https://example.test/asm',
  WAAFI_CURRENCY: 'USD',
  WAAFI_STORE_ID: 'S-TEST',
  WAAFI_HPP_KEY: 'H-TEST',
  WAAFI_WEBHOOK_SECRET: 'whsec-test',
}));

vi.mock('../config/env', () => ({
  env: {
    get WAAFI_MERCHANT_UID() {
      return envState.WAAFI_MERCHANT_UID;
    },
    get WAAFI_API_USER_ID() {
      return envState.WAAFI_API_USER_ID;
    },
    get WAAFI_API_KEY() {
      return envState.WAAFI_API_KEY;
    },
    get WAAFI_API_URL() {
      return envState.WAAFI_API_URL;
    },
    get WAAFI_CURRENCY() {
      return envState.WAAFI_CURRENCY;
    },
    get WAAFI_STORE_ID() {
      return envState.WAAFI_STORE_ID;
    },
    get WAAFI_HPP_KEY() {
      return envState.WAAFI_HPP_KEY;
    },
    get WAAFI_WEBHOOK_SECRET() {
      return envState.WAAFI_WEBHOOK_SECRET;
    },
  },
  isWaafiDirectApiConfigured: () =>
    Boolean(
      envState.WAAFI_MERCHANT_UID &&
        envState.WAAFI_API_USER_ID &&
        envState.WAAFI_API_KEY,
    ),
  isWaafiHppInquiryConfigured: () =>
    Boolean(
      envState.WAAFI_MERCHANT_UID &&
        envState.WAAFI_STORE_ID &&
        envState.WAAFI_HPP_KEY,
    ),
}));

import {
  verifyWaafiWebhookSignature,
  waafiGetTranInfo,
  waafiPurchase,
} from './waafi';

describe('waafi client', () => {
  beforeEach(() => {
    vi.restoreAllMocks();
    envState.WAAFI_MERCHANT_UID = 'M-TEST';
    envState.WAAFI_API_USER_ID = 'U-TEST';
    envState.WAAFI_API_KEY = 'K-TEST-KEY';
    envState.WAAFI_STORE_ID = 'S-TEST';
    envState.WAAFI_HPP_KEY = 'H-TEST';
  });

  it('sends API_PURCHASE and maps APPROVED state', async () => {
    const fetchMock = vi.fn().mockResolvedValue({
      status: 200,
      json: async () => ({
        responseCode: '2001',
        responseMsg: 'RCS_SUCCESS',
        params: {
          state: 'APPROVED',
          transactionId: '1268666',
          issuerTransactionId: 'ISR001',
          referenceId: 'ref1',
          txAmount: '5.00',
          accountNo: '252611****1111',
        },
      }),
    });
    vi.stubGlobal('fetch', fetchMock);

    const result = await waafiPurchase({
      referenceId: 'ref1',
      accountNo: '0611111111',
      amount: 5,
    });

    expect(result.outcome).toBe('APPROVED');
    if (result.outcome === 'NETWORK_ERROR') return;
    expect(fetchMock).toHaveBeenCalledOnce();
    const [, init] = fetchMock.mock.calls[0];
    const body = JSON.parse(String(init.body));
    expect(body.serviceName).toBe('API_PURCHASE');
    expect(body.serviceParams.paymentMethod).toBe('MWALLET_ACCOUNT');
    expect(body.serviceParams.payerInfo.accountNo).toBe('252611111111');
    expect(body.serviceParams.apiKey).toBe('K-TEST-KEY');
    if ('transactionId' in result) {
      expect(result.transactionId).toBe('1268666');
    }
  });

  it('maps provider decline without treating responseCode alone as success', async () => {
    vi.stubGlobal(
      'fetch',
      vi.fn().mockResolvedValue({
        status: 200,
        json: async () => ({
          responseCode: '2001',
          responseMsg: 'RCS_SUCCESS',
          params: { state: 'DECLINED', referenceId: 'ref2' },
        }),
      }),
    );

    const result = await waafiPurchase({
      referenceId: 'ref2',
      accountNo: '252611111111',
      amount: 5,
    });
    expect(result.outcome).toBe('DECLINED');
  });

  it('returns NOT_CONFIGURED when credentials missing', async () => {
    envState.WAAFI_API_KEY = '';
    const result = await waafiPurchase({
      referenceId: 'ref3',
      accountNo: '252611111111',
      amount: 5,
    });
    expect(result).toEqual({
      outcome: 'NOT_CONFIGURED',
      message: 'Waafi direct API is not configured.',
    });
  });

  it('returns TIMEOUT on abort', async () => {
    vi.stubGlobal(
      'fetch',
      vi.fn().mockImplementation(() => {
        const err = new Error('aborted');
        err.name = 'AbortError';
        return Promise.reject(err);
      }),
    );

    const result = await waafiPurchase({
      referenceId: 'ref4',
      accountNo: '252611111111',
      amount: 5,
    });
    expect(result.outcome).toBe('TIMEOUT');
  });

  it('inquires via HPP_GETTRANINFO', async () => {
    const fetchMock = vi.fn().mockResolvedValue({
      status: 200,
      json: async () => ({
        responseCode: '2001',
        params: {
          status: 'Approved',
          transactionId: '99',
          referenceId: 'ref5',
          tranAmount: '5.0',
          currency: 'USD',
        },
      }),
    });
    vi.stubGlobal('fetch', fetchMock);

    const result = await waafiGetTranInfo({ referenceId: 'ref5' });
    expect(result.ok).toBe(true);
    const [, init] = fetchMock.mock.calls[0];
    expect(JSON.parse(String(init.body)).serviceName).toBe('HPP_GETTRANINFO');
  });

  it('verifies webhook HMAC and rejects bad signatures', () => {
    const rawBody = Buffer.from(
      JSON.stringify({
        event: 'authorization',
        merchant_uid: 'M-TEST',
        payment: {
          reference_id: 'ref1',
          transaction_id: '1',
          amount: 5,
          currency: 'USD',
          status: 'APPROVED',
        },
      }),
      'utf8',
    );
    const timestamp = String(Math.floor(Date.now() / 1000));
    const eventId = '1151';
    const signature = createHmac('sha256', 'whsec-test')
      .update(`${timestamp}.${eventId}.${rawBody.toString('utf8')}`, 'utf8')
      .digest('hex');

    expect(
      verifyWaafiWebhookSignature({
        timestamp,
        eventId,
        signature,
        rawBody,
        secret: 'whsec-test',
      }),
    ).toEqual({ ok: true });

    expect(
      verifyWaafiWebhookSignature({
        timestamp,
        eventId,
        signature: 'deadbeef',
        rawBody,
        secret: 'whsec-test',
      }).ok,
    ).toBe(false);
  });
});
