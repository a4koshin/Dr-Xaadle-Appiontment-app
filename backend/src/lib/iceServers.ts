import { env } from "../config/env";

export type IceServerConfig = {
  urls: string | string[];
  username?: string;
  credential?: string;
};

export function getIceServers(): IceServerConfig[] {
  const stunUrls = env.STUN_URLS.split(",")
    .map((url) => url.trim())
    .filter((url) => url.length > 0);

  const servers: IceServerConfig[] = stunUrls.map((urls) => ({ urls }));

  if (env.TURN_URL && env.TURN_USERNAME && env.TURN_CREDENTIAL) {
    servers.push({
      urls: env.TURN_URL,
      username: env.TURN_USERNAME,
      credential: env.TURN_CREDENTIAL,
    });
  }

  return servers;
}
