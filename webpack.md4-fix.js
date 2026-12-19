// Webpack 4 hashes with MD4, which Node 17+ (OpenSSL 3) no longer provides, so builds
// fail with ERR_OSSL_EVP_UNSUPPORTED. Swap MD4 for SHA-256. Unlike the
// --openssl-legacy-provider flag, this works on every Node version, including Node 16.
const crypto = require('crypto');
const createHash = crypto.createHash;
crypto.createHash = (algorithm, options) => createHash(algorithm === 'md4' ? 'sha256' : algorithm, options);
