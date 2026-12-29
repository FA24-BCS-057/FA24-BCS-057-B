import { createApp } from "./app";
import { env } from "./config/env";
import { logger } from "./utils/logger";

const app = createApp();

app.listen(env.port, "0.0.0.0", () => {
  logger.info("VOTEX Backend API started", {
    port: env.port,
    docsUrl: `http://localhost:${env.port}/api/v1/docs`,
    sepoliaChainId: env.sepoliaChainId,
  });
});
