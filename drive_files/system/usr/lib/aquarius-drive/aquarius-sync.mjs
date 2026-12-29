#!/usr/bin/env node
// aquarius-drive 60dcb73, linux/
import { createRequire as nodeRequire } from "node:module";
const require = nodeRequire(import.meta.url);
var __create = Object.create;
var __defProp = Object.defineProperty;
var __getOwnPropDesc = Object.getOwnPropertyDescriptor;
var __getOwnPropNames = Object.getOwnPropertyNames;
var __getProtoOf = Object.getPrototypeOf;
var __hasOwnProp = Object.prototype.hasOwnProperty;
var __require = /* @__PURE__ */ ((x) => typeof require !== "undefined" ? require : typeof Proxy !== "undefined" ? new Proxy(x, {
  get: (a, b) => (typeof require !== "undefined" ? require : a)[b]
}) : x)(function(x) {
  if (typeof require !== "undefined") return require.apply(this, arguments);
  throw Error('Dynamic require of "' + x + '" is not supported');
});
var __commonJS = (cb, mod) => function __require2() {
  return mod || (0, cb[__getOwnPropNames(cb)[0]])((mod = { exports: {} }).exports, mod), mod.exports;
};
var __copyProps = (to, from, except, desc) => {
  if (from && typeof from === "object" || typeof from === "function") {
    for (let key3 of __getOwnPropNames(from))
      if (!__hasOwnProp.call(to, key3) && key3 !== except)
        __defProp(to, key3, { get: () => from[key3], enumerable: !(desc = __getOwnPropDesc(from, key3)) || desc.enumerable });
  }
  return to;
};
var __toESM = (mod, isNodeMode, target) => (target = mod != null ? __create(__getProtoOf(mod)) : {}, __copyProps(
  // If the importer is in node compatibility mode or this is not an ESM
  // file that has been converted to a CommonJS file using a Babel-
  // compatible transform (i.e. "__esModule" has not been set), then set
  // "default" to the CommonJS "module.exports" for node compatibility.
  isNodeMode || !mod || !mod.__esModule ? __defProp(target, "default", { value: mod, enumerable: true }) : target,
  mod
));

// node_modules/ws/lib/constants.js
var require_constants = __commonJS({
  "node_modules/ws/lib/constants.js"(exports, module) {
    "use strict";
    var BINARY_TYPES = ["nodebuffer", "arraybuffer", "fragments"];
    var hasBlob = typeof Blob !== "undefined";
    if (hasBlob) BINARY_TYPES.push("blob");
    module.exports = {
      BINARY_TYPES,
      CLOSE_TIMEOUT: 3e4,
      EMPTY_BUFFER: Buffer.alloc(0),
      GUID: "258EAFA5-E914-47DA-95CA-C5AB0DC85B11",
      hasBlob,
      kForOnEventAttribute: Symbol("kIsForOnEventAttribute"),
      kListener: Symbol("kListener"),
      kStatusCode: Symbol("status-code"),
      kWebSocket: Symbol("websocket"),
      NOOP: () => {
      }
    };
  }
});

// node_modules/ws/lib/buffer-util.js
var require_buffer_util = __commonJS({
  "node_modules/ws/lib/buffer-util.js"(exports, module) {
    "use strict";
    var { websocketMask, websocketUnmask } = __require("http");
    var {
      types: { isAnyArrayBuffer }
    } = __require("util");
    var { EMPTY_BUFFER } = require_constants();
    var FastBuffer = Buffer[Symbol.species];
    function concat(list3, totalLength) {
      if (list3.length === 0) return EMPTY_BUFFER;
      if (list3.length === 1) return list3[0];
      const target = Buffer.allocUnsafe(totalLength);
      let offset = 0;
      for (let i = 0; i < list3.length; i++) {
        const buf = list3[i];
        target.set(buf, offset);
        offset += buf.length;
      }
      if (offset < totalLength) {
        return new FastBuffer(target.buffer, target.byteOffset, offset);
      }
      return target;
    }
    function _mask(source, mask, output2, offset, length) {
      for (let i = 0; i < length; i++) {
        output2[offset + i] = source[i] ^ mask[i & 3];
      }
    }
    function _unmask(buffer, mask) {
      for (let i = 0; i < buffer.length; i++) {
        buffer[i] ^= mask[i & 3];
      }
    }
    function toArrayBuffer(buf) {
      if (buf.length === buf.buffer.byteLength) {
        return buf.buffer;
      }
      return buf.buffer.slice(buf.byteOffset, buf.byteOffset + buf.length);
    }
    function toBuffer(data) {
      toBuffer.readOnly = true;
      if (Buffer.isBuffer(data)) return data;
      let buf;
      if (isAnyArrayBuffer(data)) {
        buf = new FastBuffer(data);
      } else if (ArrayBuffer.isView(data)) {
        buf = new FastBuffer(data.buffer, data.byteOffset, data.byteLength);
      } else {
        buf = Buffer.from(data);
        toBuffer.readOnly = false;
      }
      return buf;
    }
    module.exports = {
      concat,
      mask: _mask,
      toArrayBuffer,
      toBuffer,
      unmask: _unmask
    };
    if (websocketMask) {
      module.exports.mask = function(source, mask, output2, offset, length) {
        if (length < 24) _mask(source, mask, output2, offset, length);
        else websocketMask(source, mask, output2, offset, length);
      };
      module.exports.unmask = function(buffer, mask) {
        if (buffer.length < 24) _unmask(buffer, mask);
        else websocketUnmask(buffer, mask);
      };
    } else if (!process.env.WS_NO_BUFFER_UTIL) {
      try {
        const bufferUtil = __require("bufferutil");
        module.exports.mask = function(source, mask, output2, offset, length) {
          if (length < 48) _mask(source, mask, output2, offset, length);
          else bufferUtil.mask(source, mask, output2, offset, length);
        };
        module.exports.unmask = function(buffer, mask) {
          if (buffer.length < 32) _unmask(buffer, mask);
          else bufferUtil.unmask(buffer, mask);
        };
      } catch (e) {
      }
    }
  }
});

// node_modules/ws/lib/limiter.js
var require_limiter = __commonJS({
  "node_modules/ws/lib/limiter.js"(exports, module) {
    "use strict";
    var kDone = Symbol("kDone");
    var kRun = Symbol("kRun");
    var Limiter = class {
      /**
       * Creates a new `Limiter`.
       *
       * @param {Number} [concurrency=Infinity] The maximum number of jobs allowed
       *     to run concurrently
       */
      constructor(concurrency) {
        this[kDone] = () => {
          this.pending--;
          this[kRun]();
        };
        this.concurrency = concurrency || Infinity;
        this.jobs = [];
        this.pending = 0;
      }
      /**
       * Adds a job to the queue.
       *
       * @param {Function} job The job to run
       * @public
       */
      add(job) {
        this.jobs.push(job);
        this[kRun]();
      }
      /**
       * Removes a job from the queue and runs it if possible.
       *
       * @private
       */
      [kRun]() {
        if (this.pending === this.concurrency) return;
        if (this.jobs.length) {
          const job = this.jobs.shift();
          this.pending++;
          job(this[kDone]);
        }
      }
    };
    module.exports = Limiter;
  }
});

// node_modules/ws/lib/permessage-deflate.js
var require_permessage_deflate = __commonJS({
  "node_modules/ws/lib/permessage-deflate.js"(exports, module) {
    "use strict";
    var zlib = __require("zlib");
    var bufferUtil = require_buffer_util();
    var Limiter = require_limiter();
    var { kStatusCode } = require_constants();
    var FastBuffer = Buffer[Symbol.species];
    var TRAILER = Buffer.from([0, 0, 255, 255]);
    var kPerMessageDeflate = Symbol("permessage-deflate");
    var kTotalLength = Symbol("total-length");
    var kCallback = Symbol("callback");
    var kBuffers = Symbol("buffers");
    var kError = Symbol("error");
    var windowBitsRegex = /^(?:[89]|1[0-5])$/;
    var zlibLimiter;
    var PerMessageDeflate2 = class {
      /**
       * Creates a PerMessageDeflate instance.
       *
       * @param {Object} [options] Configuration options
       * @param {(Boolean|Number)} [options.clientMaxWindowBits] Advertise support
       *     for, or request, a custom client window size
       * @param {Boolean} [options.clientNoContextTakeover=false] Advertise/
       *     acknowledge disabling of client context takeover
       * @param {Number} [options.concurrencyLimit=10] The number of concurrent
       *     calls to zlib
       * @param {Boolean} [options.isServer=false] Create the instance in either
       *     server or client mode
       * @param {Number} [options.maxPayload=0] The maximum allowed message length
       * @param {(Boolean|Number)} [options.serverMaxWindowBits] Request/confirm the
       *     use of a custom server window size
       * @param {Boolean} [options.serverNoContextTakeover=false] Request/accept
       *     disabling of server context takeover
       * @param {Number} [options.threshold=1024] Size (in bytes) below which
       *     messages should not be compressed if context takeover is disabled
       * @param {Object} [options.zlibDeflateOptions] Options to pass to zlib on
       *     deflate
       * @param {Object} [options.zlibInflateOptions] Options to pass to zlib on
       *     inflate
       */
      constructor(options) {
        this._options = options || {};
        this._threshold = this._options.threshold !== void 0 ? this._options.threshold : 1024;
        this._maxPayload = this._options.maxPayload | 0;
        this._isServer = !!this._options.isServer;
        this._deflate = null;
        this._inflate = null;
        this.params = null;
        if (!zlibLimiter) {
          const concurrency = this._options.concurrencyLimit !== void 0 ? this._options.concurrencyLimit : 10;
          zlibLimiter = new Limiter(concurrency);
        }
      }
      /**
       * @type {String}
       */
      static get extensionName() {
        return "permessage-deflate";
      }
      /**
       * Create an extension negotiation offer.
       *
       * @return {Object} Extension parameters
       * @public
       */
      offer() {
        const params = {};
        if (this._options.serverNoContextTakeover) {
          params.server_no_context_takeover = true;
        }
        if (this._options.clientNoContextTakeover) {
          params.client_no_context_takeover = true;
        }
        if (this._options.serverMaxWindowBits) {
          params.server_max_window_bits = this._options.serverMaxWindowBits;
        }
        if (this._options.clientMaxWindowBits) {
          params.client_max_window_bits = this._options.clientMaxWindowBits;
        } else if (this._options.clientMaxWindowBits == null) {
          params.client_max_window_bits = true;
        }
        return params;
      }
      /**
       * Accept an extension negotiation offer/response.
       *
       * @param {Array} configurations The extension negotiation offers/response
       * @return {Object} Accepted configuration
       * @public
       */
      accept(configurations) {
        configurations = this.normalizeParams(configurations);
        this.params = this._isServer ? this.acceptAsServer(configurations) : this.acceptAsClient(configurations);
        return this.params;
      }
      /**
       * Releases all resources used by the extension.
       *
       * @public
       */
      cleanup() {
        if (this._inflate) {
          this._inflate.close();
          this._inflate = null;
        }
        if (this._deflate) {
          const callback = this._deflate[kCallback];
          this._deflate.close();
          this._deflate = null;
          if (callback) {
            callback(
              new Error(
                "The deflate stream was closed while data was being processed"
              )
            );
          }
        }
      }
      /**
       *  Accept an extension negotiation offer.
       *
       * @param {Array} offers The extension negotiation offers
       * @return {Object} Accepted configuration
       * @private
       */
      acceptAsServer(offers) {
        const opts = this._options;
        const accepted = offers.find((params) => {
          if (opts.serverNoContextTakeover === false && params.server_no_context_takeover || params.server_max_window_bits && (opts.serverMaxWindowBits === false || typeof opts.serverMaxWindowBits === "number" && opts.serverMaxWindowBits > params.server_max_window_bits) || typeof opts.clientMaxWindowBits === "number" && (typeof params.client_max_window_bits === "number" ? opts.clientMaxWindowBits > params.client_max_window_bits : !params.client_max_window_bits)) {
            return false;
          }
          return true;
        });
        if (!accepted) {
          throw new Error("None of the extension offers can be accepted");
        }
        if (opts.serverNoContextTakeover) {
          accepted.server_no_context_takeover = true;
        }
        if (opts.clientNoContextTakeover) {
          accepted.client_no_context_takeover = true;
        }
        if (typeof opts.serverMaxWindowBits === "number") {
          accepted.server_max_window_bits = opts.serverMaxWindowBits;
        }
        if (typeof opts.clientMaxWindowBits === "number") {
          accepted.client_max_window_bits = opts.clientMaxWindowBits;
        } else if (accepted.client_max_window_bits === true || opts.clientMaxWindowBits === false) {
          delete accepted.client_max_window_bits;
        }
        return accepted;
      }
      /**
       * Accept the extension negotiation response.
       *
       * @param {Array} response The extension negotiation response
       * @return {Object} Accepted configuration
       * @private
       */
      acceptAsClient(response) {
        const params = response[0];
        if (this._options.clientNoContextTakeover === false && params.client_no_context_takeover) {
          throw new Error('Unexpected parameter "client_no_context_takeover"');
        }
        if (!params.client_max_window_bits) {
          if (typeof this._options.clientMaxWindowBits === "number") {
            params.client_max_window_bits = this._options.clientMaxWindowBits;
          }
        } else if (this._options.clientMaxWindowBits === false || typeof this._options.clientMaxWindowBits === "number" && params.client_max_window_bits > this._options.clientMaxWindowBits) {
          throw new Error(
            'Unexpected or invalid parameter "client_max_window_bits"'
          );
        }
        return params;
      }
      /**
       * Normalize parameters.
       *
       * @param {Array} configurations The extension negotiation offers/response
       * @return {Array} The offers/response with normalized parameters
       * @private
       */
      normalizeParams(configurations) {
        configurations.forEach((params) => {
          Object.keys(params).forEach((key3) => {
            let value = params[key3];
            if (value.length > 1) {
              throw new Error(`Parameter "${key3}" must have only a single value`);
            }
            value = value[0];
            if (key3 === "client_max_window_bits") {
              if (value !== true) {
                if (!windowBitsRegex.test(value)) {
                  throw new TypeError(
                    `Invalid value for parameter "${key3}": ${value}`
                  );
                }
                value = +value;
              } else if (!this._isServer) {
                throw new TypeError(
                  `Invalid value for parameter "${key3}": ${value}`
                );
              }
            } else if (key3 === "server_max_window_bits") {
              if (!windowBitsRegex.test(value)) {
                throw new TypeError(
                  `Invalid value for parameter "${key3}": ${value}`
                );
              }
              value = +value;
            } else if (key3 === "client_no_context_takeover" || key3 === "server_no_context_takeover") {
              if (value !== true) {
                throw new TypeError(
                  `Invalid value for parameter "${key3}": ${value}`
                );
              }
            } else {
              throw new Error(`Unknown parameter "${key3}"`);
            }
            params[key3] = value;
          });
        });
        return configurations;
      }
      /**
       * Decompress data. Concurrency limited.
       *
       * @param {Buffer} data Compressed data
       * @param {Boolean} fin Specifies whether or not this is the last fragment
       * @param {Function} callback Callback
       * @public
       */
      decompress(data, fin, callback) {
        zlibLimiter.add((done) => {
          this._decompress(data, fin, (err, result) => {
            done();
            callback(err, result);
          });
        });
      }
      /**
       * Compress data. Concurrency limited.
       *
       * @param {(Buffer|String)} data Data to compress
       * @param {Boolean} fin Specifies whether or not this is the last fragment
       * @param {Function} callback Callback
       * @public
       */
      compress(data, fin, callback) {
        zlibLimiter.add((done) => {
          this._compress(data, fin, (err, result) => {
            done();
            callback(err, result);
          });
        });
      }
      /**
       * Decompress data.
       *
       * @param {Buffer} data Compressed data
       * @param {Boolean} fin Specifies whether or not this is the last fragment
       * @param {Function} callback Callback
       * @private
       */
      _decompress(data, fin, callback) {
        const endpoint = this._isServer ? "client" : "server";
        if (!this._inflate) {
          const key3 = `${endpoint}_max_window_bits`;
          const windowBits = typeof this.params[key3] !== "number" ? zlib.Z_DEFAULT_WINDOWBITS : this.params[key3];
          this._inflate = zlib.createInflateRaw({
            ...this._options.zlibInflateOptions,
            windowBits
          });
          this._inflate[kPerMessageDeflate] = this;
          this._inflate[kTotalLength] = 0;
          this._inflate[kBuffers] = [];
          this._inflate.on("error", inflateOnError);
          this._inflate.on("data", inflateOnData);
        }
        this._inflate[kCallback] = callback;
        this._inflate.write(data);
        if (fin) this._inflate.write(TRAILER);
        this._inflate.flush(() => {
          const err = this._inflate[kError];
          if (err) {
            this._inflate.close();
            this._inflate = null;
            callback(err);
            return;
          }
          const data2 = bufferUtil.concat(
            this._inflate[kBuffers],
            this._inflate[kTotalLength]
          );
          if (this._inflate._readableState.endEmitted) {
            this._inflate.close();
            this._inflate = null;
          } else {
            this._inflate[kTotalLength] = 0;
            this._inflate[kBuffers] = [];
            if (fin && this.params[`${endpoint}_no_context_takeover`]) {
              this._inflate.reset();
            }
          }
          callback(null, data2);
        });
      }
      /**
       * Compress data.
       *
       * @param {(Buffer|String)} data Data to compress
       * @param {Boolean} fin Specifies whether or not this is the last fragment
       * @param {Function} callback Callback
       * @private
       */
      _compress(data, fin, callback) {
        const endpoint = this._isServer ? "server" : "client";
        if (!this._deflate) {
          const key3 = `${endpoint}_max_window_bits`;
          const windowBits = typeof this.params[key3] !== "number" ? zlib.Z_DEFAULT_WINDOWBITS : this.params[key3];
          this._deflate = zlib.createDeflateRaw({
            ...this._options.zlibDeflateOptions,
            windowBits
          });
          this._deflate[kTotalLength] = 0;
          this._deflate[kBuffers] = [];
          this._deflate.on("data", deflateOnData);
        }
        this._deflate[kCallback] = callback;
        this._deflate.write(data);
        this._deflate.flush(zlib.Z_SYNC_FLUSH, () => {
          if (!this._deflate) {
            return;
          }
          let data2 = bufferUtil.concat(
            this._deflate[kBuffers],
            this._deflate[kTotalLength]
          );
          if (fin) {
            data2 = new FastBuffer(data2.buffer, data2.byteOffset, data2.length - 4);
          }
          this._deflate[kCallback] = null;
          this._deflate[kTotalLength] = 0;
          this._deflate[kBuffers] = [];
          if (fin && this.params[`${endpoint}_no_context_takeover`]) {
            this._deflate.reset();
          }
          callback(null, data2);
        });
      }
    };
    module.exports = PerMessageDeflate2;
    function deflateOnData(chunk) {
      this[kBuffers].push(chunk);
      this[kTotalLength] += chunk.length;
    }
    function inflateOnData(chunk) {
      this[kTotalLength] += chunk.length;
      if (this[kPerMessageDeflate]._maxPayload < 1 || this[kTotalLength] <= this[kPerMessageDeflate]._maxPayload) {
        this[kBuffers].push(chunk);
        return;
      }
      this[kError] = new RangeError("Max payload size exceeded");
      this[kError].code = "WS_ERR_UNSUPPORTED_MESSAGE_LENGTH";
      this[kError][kStatusCode] = 1009;
      this.removeListener("data", inflateOnData);
      this.reset();
    }
    function inflateOnError(err) {
      this[kPerMessageDeflate]._inflate = null;
      if (this[kError]) {
        this[kCallback](this[kError]);
        return;
      }
      err[kStatusCode] = 1007;
      this[kCallback](err);
    }
  }
});

// node_modules/ws/lib/validation.js
var require_validation = __commonJS({
  "node_modules/ws/lib/validation.js"(exports, module) {
    "use strict";
    var { isUtf8 } = __require("buffer");
    var { hasBlob } = require_constants();
    var tokenChars = [
      0,
      0,
      0,
      0,
      0,
      0,
      0,
      0,
      0,
      0,
      0,
      0,
      0,
      0,
      0,
      0,
      // 0 - 15
      0,
      0,
      0,
      0,
      0,
      0,
      0,
      0,
      0,
      0,
      0,
      0,
      0,
      0,
      0,
      0,
      // 16 - 31
      0,
      1,
      0,
      1,
      1,
      1,
      1,
      1,
      0,
      0,
      1,
      1,
      0,
      1,
      1,
      0,
      // 32 - 47
      1,
      1,
      1,
      1,
      1,
      1,
      1,
      1,
      1,
      1,
      0,
      0,
      0,
      0,
      0,
      0,
      // 48 - 63
      0,
      1,
      1,
      1,
      1,
      1,
      1,
      1,
      1,
      1,
      1,
      1,
      1,
      1,
      1,
      1,
      // 64 - 79
      1,
      1,
      1,
      1,
      1,
      1,
      1,
      1,
      1,
      1,
      1,
      0,
      0,
      0,
      1,
      1,
      // 80 - 95
      1,
      1,
      1,
      1,
      1,
      1,
      1,
      1,
      1,
      1,
      1,
      1,
      1,
      1,
      1,
      1,
      // 96 - 111
      1,
      1,
      1,
      1,
      1,
      1,
      1,
      1,
      1,
      1,
      1,
      0,
      1,
      0,
      1,
      0
      // 112 - 127
    ];
    function isValidStatusCode(code) {
      return code >= 1e3 && code <= 1014 && code !== 1004 && code !== 1005 && code !== 1006 || code >= 3e3 && code <= 4999;
    }
    function _isValidUTF8(buf) {
      const len = buf.length;
      let i = 0;
      while (i < len) {
        if ((buf[i] & 128) === 0) {
          i++;
        } else if ((buf[i] & 224) === 192) {
          if (i + 1 === len || (buf[i + 1] & 192) !== 128 || (buf[i] & 254) === 192) {
            return false;
          }
          i += 2;
        } else if ((buf[i] & 240) === 224) {
          if (i + 2 >= len || (buf[i + 1] & 192) !== 128 || (buf[i + 2] & 192) !== 128 || buf[i] === 224 && (buf[i + 1] & 224) === 128 || // Overlong
          buf[i] === 237 && (buf[i + 1] & 224) === 160) {
            return false;
          }
          i += 3;
        } else if ((buf[i] & 248) === 240) {
          if (i + 3 >= len || (buf[i + 1] & 192) !== 128 || (buf[i + 2] & 192) !== 128 || (buf[i + 3] & 192) !== 128 || buf[i] === 240 && (buf[i + 1] & 240) === 128 || // Overlong
          buf[i] === 244 && buf[i + 1] > 143 || buf[i] > 244) {
            return false;
          }
          i += 4;
        } else {
          return false;
        }
      }
      return true;
    }
    function isBlob(value) {
      return hasBlob && typeof value === "object" && typeof value.arrayBuffer === "function" && typeof value.type === "string" && typeof value.stream === "function" && (value[Symbol.toStringTag] === "Blob" || value[Symbol.toStringTag] === "File");
    }
    module.exports = {
      isBlob,
      isValidStatusCode,
      isValidUTF8: _isValidUTF8,
      tokenChars
    };
    if (isUtf8) {
      module.exports.isValidUTF8 = function(buf) {
        return buf.length < 24 ? _isValidUTF8(buf) : isUtf8(buf);
      };
    } else if (!process.env.WS_NO_UTF_8_VALIDATE) {
      try {
        const isValidUTF8 = __require("utf-8-validate");
        module.exports.isValidUTF8 = function(buf) {
          return buf.length < 32 ? _isValidUTF8(buf) : isValidUTF8(buf);
        };
      } catch (e) {
      }
    }
  }
});

// node_modules/ws/lib/receiver.js
var require_receiver = __commonJS({
  "node_modules/ws/lib/receiver.js"(exports, module) {
    "use strict";
    var { Writable: Writable2 } = __require("stream");
    var PerMessageDeflate2 = require_permessage_deflate();
    var {
      BINARY_TYPES,
      EMPTY_BUFFER,
      kStatusCode,
      kWebSocket
    } = require_constants();
    var { concat, toArrayBuffer, unmask } = require_buffer_util();
    var { isValidStatusCode, isValidUTF8 } = require_validation();
    var FastBuffer = Buffer[Symbol.species];
    var GET_INFO = 0;
    var GET_PAYLOAD_LENGTH_16 = 1;
    var GET_PAYLOAD_LENGTH_64 = 2;
    var GET_MASK = 3;
    var GET_DATA = 4;
    var INFLATING = 5;
    var DEFER_EVENT = 6;
    var Receiver2 = class extends Writable2 {
      /**
       * Creates a Receiver instance.
       *
       * @param {Object} [options] Options object
       * @param {Boolean} [options.allowSynchronousEvents=true] Specifies whether
       *     any of the `'message'`, `'ping'`, and `'pong'` events can be emitted
       *     multiple times in the same tick
       * @param {String} [options.binaryType=nodebuffer] The type for binary data
       * @param {Object} [options.extensions] An object containing the negotiated
       *     extensions
       * @param {Boolean} [options.isServer=false] Specifies whether to operate in
       *     client or server mode
       * @param {Number} [options.maxBufferedChunks=0] The maximum number of
       *     buffered data chunks
       * @param {Number} [options.maxFragments=0] The maximum number of message
       *     fragments
       * @param {Number} [options.maxPayload=0] The maximum allowed message length
       * @param {Boolean} [options.skipUTF8Validation=false] Specifies whether or
       *     not to skip UTF-8 validation for text and close messages
       */
      constructor(options = {}) {
        super();
        this._allowSynchronousEvents = options.allowSynchronousEvents !== void 0 ? options.allowSynchronousEvents : true;
        this._binaryType = options.binaryType || BINARY_TYPES[0];
        this._extensions = options.extensions || {};
        this._isServer = !!options.isServer;
        this._maxBufferedChunks = options.maxBufferedChunks | 0;
        this._maxFragments = options.maxFragments | 0;
        this._maxPayload = options.maxPayload | 0;
        this._skipUTF8Validation = !!options.skipUTF8Validation;
        this[kWebSocket] = void 0;
        this._bufferedBytes = 0;
        this._buffers = [];
        this._compressed = false;
        this._payloadLength = 0;
        this._mask = void 0;
        this._fragmented = 0;
        this._masked = false;
        this._fin = false;
        this._opcode = 0;
        this._totalPayloadLength = 0;
        this._messageLength = 0;
        this._numFragments = 0;
        this._fragments = [];
        this._errored = false;
        this._loop = false;
        this._state = GET_INFO;
      }
      /**
       * Implements `Writable.prototype._write()`.
       *
       * @param {Buffer} chunk The chunk of data to write
       * @param {String} encoding The character encoding of `chunk`
       * @param {Function} cb Callback
       * @private
       */
      _write(chunk, encoding, cb) {
        if (this._opcode === 8 && this._state == GET_INFO) return cb();
        if (this._maxBufferedChunks > 0 && this._buffers.length >= this._maxBufferedChunks) {
          cb(
            this.createError(
              RangeError,
              "Too many buffered chunks",
              false,
              1008,
              "WS_ERR_TOO_MANY_BUFFERED_PARTS"
            )
          );
          return;
        }
        this._bufferedBytes += chunk.length;
        this._buffers.push(chunk);
        this.startLoop(cb);
      }
      /**
       * Consumes `n` bytes from the buffered data.
       *
       * @param {Number} n The number of bytes to consume
       * @return {Buffer} The consumed bytes
       * @private
       */
      consume(n) {
        this._bufferedBytes -= n;
        if (n === this._buffers[0].length) return this._buffers.shift();
        if (n < this._buffers[0].length) {
          const buf = this._buffers[0];
          this._buffers[0] = new FastBuffer(
            buf.buffer,
            buf.byteOffset + n,
            buf.length - n
          );
          return new FastBuffer(buf.buffer, buf.byteOffset, n);
        }
        const dst = Buffer.allocUnsafe(n);
        do {
          const buf = this._buffers[0];
          const offset = dst.length - n;
          if (n >= buf.length) {
            dst.set(this._buffers.shift(), offset);
          } else {
            dst.set(new Uint8Array(buf.buffer, buf.byteOffset, n), offset);
            this._buffers[0] = new FastBuffer(
              buf.buffer,
              buf.byteOffset + n,
              buf.length - n
            );
          }
          n -= buf.length;
        } while (n > 0);
        return dst;
      }
      /**
       * Starts the parsing loop.
       *
       * @param {Function} cb Callback
       * @private
       */
      startLoop(cb) {
        this._loop = true;
        do {
          switch (this._state) {
            case GET_INFO:
              this.getInfo(cb);
              break;
            case GET_PAYLOAD_LENGTH_16:
              this.getPayloadLength16(cb);
              break;
            case GET_PAYLOAD_LENGTH_64:
              this.getPayloadLength64(cb);
              break;
            case GET_MASK:
              this.getMask();
              break;
            case GET_DATA:
              this.getData(cb);
              break;
            case INFLATING:
            case DEFER_EVENT:
              this._loop = false;
              return;
          }
        } while (this._loop);
        if (!this._errored) cb();
      }
      /**
       * Reads the first two bytes of a frame.
       *
       * @param {Function} cb Callback
       * @private
       */
      getInfo(cb) {
        if (this._bufferedBytes < 2) {
          this._loop = false;
          return;
        }
        let buf = this._buffers[0];
        if (buf.length > 2) {
          this._bufferedBytes -= 2;
          this._buffers[0] = new FastBuffer(
            buf.buffer,
            buf.byteOffset + 2,
            buf.length - 2
          );
        } else {
          buf = this.consume(2);
        }
        if ((buf[0] & 48) !== 0) {
          const error = this.createError(
            RangeError,
            "RSV2 and RSV3 must be clear",
            true,
            1002,
            "WS_ERR_UNEXPECTED_RSV_2_3"
          );
          cb(error);
          return;
        }
        const compressed = (buf[0] & 64) === 64;
        if (compressed && !this._extensions[PerMessageDeflate2.extensionName]) {
          const error = this.createError(
            RangeError,
            "RSV1 must be clear",
            true,
            1002,
            "WS_ERR_UNEXPECTED_RSV_1"
          );
          cb(error);
          return;
        }
        this._fin = (buf[0] & 128) === 128;
        this._opcode = buf[0] & 15;
        this._payloadLength = buf[1] & 127;
        if (this._opcode === 0) {
          if (compressed) {
            const error = this.createError(
              RangeError,
              "RSV1 must be clear",
              true,
              1002,
              "WS_ERR_UNEXPECTED_RSV_1"
            );
            cb(error);
            return;
          }
          if (!this._fragmented) {
            const error = this.createError(
              RangeError,
              "invalid opcode 0",
              true,
              1002,
              "WS_ERR_INVALID_OPCODE"
            );
            cb(error);
            return;
          }
          this._opcode = this._fragmented;
        } else if (this._opcode === 1 || this._opcode === 2) {
          if (this._fragmented) {
            const error = this.createError(
              RangeError,
              `invalid opcode ${this._opcode}`,
              true,
              1002,
              "WS_ERR_INVALID_OPCODE"
            );
            cb(error);
            return;
          }
          this._compressed = compressed;
        } else if (this._opcode > 7 && this._opcode < 11) {
          if (!this._fin) {
            const error = this.createError(
              RangeError,
              "FIN must be set",
              true,
              1002,
              "WS_ERR_EXPECTED_FIN"
            );
            cb(error);
            return;
          }
          if (compressed) {
            const error = this.createError(
              RangeError,
              "RSV1 must be clear",
              true,
              1002,
              "WS_ERR_UNEXPECTED_RSV_1"
            );
            cb(error);
            return;
          }
          if (this._payloadLength > 125 || this._opcode === 8 && this._payloadLength === 1) {
            const error = this.createError(
              RangeError,
              `invalid payload length ${this._payloadLength}`,
              true,
              1002,
              "WS_ERR_INVALID_CONTROL_PAYLOAD_LENGTH"
            );
            cb(error);
            return;
          }
        } else {
          const error = this.createError(
            RangeError,
            `invalid opcode ${this._opcode}`,
            true,
            1002,
            "WS_ERR_INVALID_OPCODE"
          );
          cb(error);
          return;
        }
        if (!this._fin && !this._fragmented) this._fragmented = this._opcode;
        this._masked = (buf[1] & 128) === 128;
        if (this._isServer) {
          if (!this._masked) {
            const error = this.createError(
              RangeError,
              "MASK must be set",
              true,
              1002,
              "WS_ERR_EXPECTED_MASK"
            );
            cb(error);
            return;
          }
        } else if (this._masked) {
          const error = this.createError(
            RangeError,
            "MASK must be clear",
            true,
            1002,
            "WS_ERR_UNEXPECTED_MASK"
          );
          cb(error);
          return;
        }
        if (this._payloadLength === 126) this._state = GET_PAYLOAD_LENGTH_16;
        else if (this._payloadLength === 127) this._state = GET_PAYLOAD_LENGTH_64;
        else this.haveLength(cb);
      }
      /**
       * Gets extended payload length (7+16).
       *
       * @param {Function} cb Callback
       * @private
       */
      getPayloadLength16(cb) {
        if (this._bufferedBytes < 2) {
          this._loop = false;
          return;
        }
        this._payloadLength = this.consume(2).readUInt16BE(0);
        this.haveLength(cb);
      }
      /**
       * Gets extended payload length (7+64).
       *
       * @param {Function} cb Callback
       * @private
       */
      getPayloadLength64(cb) {
        if (this._bufferedBytes < 8) {
          this._loop = false;
          return;
        }
        const buf = this.consume(8);
        const num = buf.readUInt32BE(0);
        if (num > Math.pow(2, 53 - 32) - 1) {
          const error = this.createError(
            RangeError,
            "Unsupported WebSocket frame: payload length > 2^53 - 1",
            false,
            1009,
            "WS_ERR_UNSUPPORTED_DATA_PAYLOAD_LENGTH"
          );
          cb(error);
          return;
        }
        this._payloadLength = num * Math.pow(2, 32) + buf.readUInt32BE(4);
        this.haveLength(cb);
      }
      /**
       * Payload length has been read.
       *
       * @param {Function} cb Callback
       * @private
       */
      haveLength(cb) {
        if (this._payloadLength && this._opcode < 8) {
          this._totalPayloadLength += this._payloadLength;
          if (this._totalPayloadLength > this._maxPayload && this._maxPayload > 0) {
            const error = this.createError(
              RangeError,
              "Max payload size exceeded",
              false,
              1009,
              "WS_ERR_UNSUPPORTED_MESSAGE_LENGTH"
            );
            cb(error);
            return;
          }
        }
        if (this._masked) this._state = GET_MASK;
        else this._state = GET_DATA;
      }
      /**
       * Reads mask bytes.
       *
       * @private
       */
      getMask() {
        if (this._bufferedBytes < 4) {
          this._loop = false;
          return;
        }
        this._mask = this.consume(4);
        this._state = GET_DATA;
      }
      /**
       * Reads data bytes.
       *
       * @param {Function} cb Callback
       * @private
       */
      getData(cb) {
        let data = EMPTY_BUFFER;
        if (this._payloadLength) {
          if (this._bufferedBytes < this._payloadLength) {
            this._loop = false;
            return;
          }
          data = this.consume(this._payloadLength);
          if (this._masked && (this._mask[0] | this._mask[1] | this._mask[2] | this._mask[3]) !== 0) {
            unmask(data, this._mask);
          }
        }
        this._mask = void 0;
        if (this._opcode > 7) {
          this.controlMessage(data, cb);
          return;
        }
        if (this._maxFragments > 0 && ++this._numFragments > this._maxFragments) {
          const error = this.createError(
            RangeError,
            "Too many message fragments",
            false,
            1008,
            "WS_ERR_TOO_MANY_BUFFERED_PARTS"
          );
          cb(error);
          return;
        }
        if (this._compressed) {
          this._state = INFLATING;
          this.decompress(data, cb);
          return;
        }
        if (data.length) {
          this._messageLength = this._totalPayloadLength;
          this._fragments.push(data);
        }
        this.dataMessage(cb);
      }
      /**
       * Decompresses data.
       *
       * @param {Buffer} data Compressed data
       * @param {Function} cb Callback
       * @private
       */
      decompress(data, cb) {
        const perMessageDeflate = this._extensions[PerMessageDeflate2.extensionName];
        perMessageDeflate.decompress(data, this._fin, (err, buf) => {
          if (err) return cb(err);
          if (buf.length) {
            this._messageLength += buf.length;
            if (this._messageLength > this._maxPayload && this._maxPayload > 0) {
              const error = this.createError(
                RangeError,
                "Max payload size exceeded",
                false,
                1009,
                "WS_ERR_UNSUPPORTED_MESSAGE_LENGTH"
              );
              cb(error);
              return;
            }
            this._fragments.push(buf);
          }
          this.dataMessage(cb);
          if (this._state === GET_INFO) this.startLoop(cb);
        });
      }
      /**
       * Handles a data message.
       *
       * @param {Function} cb Callback
       * @private
       */
      dataMessage(cb) {
        if (!this._fin) {
          this._state = GET_INFO;
          return;
        }
        const messageLength = this._messageLength;
        const fragments = this._fragments;
        this._totalPayloadLength = 0;
        this._messageLength = 0;
        this._fragmented = 0;
        this._numFragments = 0;
        this._fragments = [];
        if (this._opcode === 2) {
          let data;
          if (this._binaryType === "nodebuffer") {
            data = concat(fragments, messageLength);
          } else if (this._binaryType === "arraybuffer") {
            data = toArrayBuffer(concat(fragments, messageLength));
          } else if (this._binaryType === "blob") {
            data = new Blob(fragments);
          } else {
            data = fragments;
          }
          if (this._allowSynchronousEvents) {
            this.emit("message", data, true);
            this._state = GET_INFO;
          } else {
            this._state = DEFER_EVENT;
            setImmediate(() => {
              this.emit("message", data, true);
              this._state = GET_INFO;
              this.startLoop(cb);
            });
          }
        } else {
          const buf = concat(fragments, messageLength);
          if (!this._skipUTF8Validation && !isValidUTF8(buf)) {
            const error = this.createError(
              Error,
              "invalid UTF-8 sequence",
              true,
              1007,
              "WS_ERR_INVALID_UTF8"
            );
            cb(error);
            return;
          }
          if (this._state === INFLATING || this._allowSynchronousEvents) {
            this.emit("message", buf, false);
            this._state = GET_INFO;
          } else {
            this._state = DEFER_EVENT;
            setImmediate(() => {
              this.emit("message", buf, false);
              this._state = GET_INFO;
              this.startLoop(cb);
            });
          }
        }
      }
      /**
       * Handles a control message.
       *
       * @param {Buffer} data Data to handle
       * @return {(Error|RangeError|undefined)} A possible error
       * @private
       */
      controlMessage(data, cb) {
        if (this._opcode === 8) {
          if (data.length === 0) {
            this._loop = false;
            this.emit("conclude", 1005, EMPTY_BUFFER);
            this.end();
          } else {
            const code = data.readUInt16BE(0);
            if (!isValidStatusCode(code)) {
              const error = this.createError(
                RangeError,
                `invalid status code ${code}`,
                true,
                1002,
                "WS_ERR_INVALID_CLOSE_CODE"
              );
              cb(error);
              return;
            }
            const buf = new FastBuffer(
              data.buffer,
              data.byteOffset + 2,
              data.length - 2
            );
            if (!this._skipUTF8Validation && !isValidUTF8(buf)) {
              const error = this.createError(
                Error,
                "invalid UTF-8 sequence",
                true,
                1007,
                "WS_ERR_INVALID_UTF8"
              );
              cb(error);
              return;
            }
            this._loop = false;
            this.emit("conclude", code, buf);
            this.end();
          }
          this._state = GET_INFO;
          return;
        }
        if (this._allowSynchronousEvents) {
          this.emit(this._opcode === 9 ? "ping" : "pong", data);
          this._state = GET_INFO;
        } else {
          this._state = DEFER_EVENT;
          setImmediate(() => {
            this.emit(this._opcode === 9 ? "ping" : "pong", data);
            this._state = GET_INFO;
            this.startLoop(cb);
          });
        }
      }
      /**
       * Builds an error object.
       *
       * @param {function(new:Error|RangeError)} ErrorCtor The error constructor
       * @param {String} message The error message
       * @param {Boolean} prefix Specifies whether or not to add a default prefix to
       *     `message`
       * @param {Number} statusCode The status code
       * @param {String} errorCode The exposed error code
       * @return {(Error|RangeError)} The error
       * @private
       */
      createError(ErrorCtor, message, prefix, statusCode, errorCode) {
        this._loop = false;
        this._errored = true;
        const err = new ErrorCtor(
          prefix ? `Invalid WebSocket frame: ${message}` : message
        );
        Error.captureStackTrace(err, this.createError);
        err.code = errorCode;
        err[kStatusCode] = statusCode;
        return err;
      }
    };
    module.exports = Receiver2;
  }
});

// node_modules/ws/lib/sender.js
var require_sender = __commonJS({
  "node_modules/ws/lib/sender.js"(exports, module) {
    "use strict";
    var { Duplex } = __require("stream");
    var { randomFillSync } = __require("crypto");
    var {
      types: { isUint8Array }
    } = __require("util");
    var PerMessageDeflate2 = require_permessage_deflate();
    var { EMPTY_BUFFER, kWebSocket, NOOP } = require_constants();
    var { isBlob, isValidStatusCode } = require_validation();
    var { mask: applyMask, toBuffer } = require_buffer_util();
    var kByteLength = Symbol("kByteLength");
    var maskBuffer = Buffer.alloc(4);
    var RANDOM_POOL_SIZE = 8 * 1024;
    var randomPool;
    var randomPoolPointer = RANDOM_POOL_SIZE;
    var DEFAULT = 0;
    var DEFLATING = 1;
    var GET_BLOB_DATA = 2;
    var Sender3 = class _Sender {
      /**
       * Creates a Sender instance.
       *
       * @param {Duplex} socket The connection socket
       * @param {Object} [extensions] An object containing the negotiated extensions
       * @param {Function} [generateMask] The function used to generate the masking
       *     key
       */
      constructor(socket, extensions, generateMask) {
        this._extensions = extensions || {};
        if (generateMask) {
          this._generateMask = generateMask;
          this._maskBuffer = Buffer.alloc(4);
        }
        this._socket = socket;
        this._firstFragment = true;
        this._compress = false;
        this._bufferedBytes = 0;
        this._queue = [];
        this._state = DEFAULT;
        this.onerror = NOOP;
        this[kWebSocket] = void 0;
      }
      /**
       * Frames a piece of data according to the HyBi WebSocket protocol.
       *
       * @param {(Buffer|String)} data The data to frame
       * @param {Object} options Options object
       * @param {Boolean} [options.fin=false] Specifies whether or not to set the
       *     FIN bit
       * @param {Function} [options.generateMask] The function used to generate the
       *     masking key
       * @param {Boolean} [options.mask=false] Specifies whether or not to mask
       *     `data`
       * @param {Buffer} [options.maskBuffer] The buffer used to store the masking
       *     key
       * @param {Number} options.opcode The opcode
       * @param {Boolean} [options.readOnly=false] Specifies whether `data` can be
       *     modified
       * @param {Boolean} [options.rsv1=false] Specifies whether or not to set the
       *     RSV1 bit
       * @return {(Buffer|String)[]} The framed data
       * @public
       */
      static frame(data, options) {
        let mask;
        let merge = false;
        let offset = 2;
        let skipMasking = false;
        if (options.mask) {
          mask = options.maskBuffer || maskBuffer;
          if (options.generateMask) {
            options.generateMask(mask);
          } else {
            if (randomPoolPointer === RANDOM_POOL_SIZE) {
              if (randomPool === void 0) {
                randomPool = Buffer.alloc(RANDOM_POOL_SIZE);
              }
              randomFillSync(randomPool, 0, RANDOM_POOL_SIZE);
              randomPoolPointer = 0;
            }
            mask[0] = randomPool[randomPoolPointer++];
            mask[1] = randomPool[randomPoolPointer++];
            mask[2] = randomPool[randomPoolPointer++];
            mask[3] = randomPool[randomPoolPointer++];
          }
          skipMasking = (mask[0] | mask[1] | mask[2] | mask[3]) === 0;
          offset = 6;
        }
        let dataLength;
        if (typeof data === "string") {
          if ((!options.mask || skipMasking) && options[kByteLength] !== void 0) {
            dataLength = options[kByteLength];
          } else {
            data = Buffer.from(data);
            dataLength = data.length;
          }
        } else {
          dataLength = data.length;
          merge = options.mask && options.readOnly && !skipMasking;
        }
        let payloadLength = dataLength;
        if (dataLength >= 65536) {
          offset += 8;
          payloadLength = 127;
        } else if (dataLength > 125) {
          offset += 2;
          payloadLength = 126;
        }
        const target = Buffer.allocUnsafe(merge ? dataLength + offset : offset);
        target[0] = options.fin ? options.opcode | 128 : options.opcode;
        if (options.rsv1) target[0] |= 64;
        target[1] = payloadLength;
        if (payloadLength === 126) {
          target.writeUInt16BE(dataLength, 2);
        } else if (payloadLength === 127) {
          target[2] = target[3] = 0;
          target.writeUIntBE(dataLength, 4, 6);
        }
        if (!options.mask) {
          return dataLength ? [target, data] : [target];
        }
        target[1] |= 128;
        target[offset - 4] = mask[0];
        target[offset - 3] = mask[1];
        target[offset - 2] = mask[2];
        target[offset - 1] = mask[3];
        if (!dataLength) return [target];
        if (skipMasking) return [target, data];
        if (merge) {
          applyMask(data, mask, target, offset, dataLength);
          return [target];
        }
        applyMask(data, mask, data, 0, dataLength);
        return [target, data];
      }
      /**
       * Sends a close message to the other peer.
       *
       * @param {Number} [code] The status code component of the body
       * @param {(String|Buffer)} [data] The message component of the body
       * @param {Boolean} [mask=false] Specifies whether or not to mask the message
       * @param {Function} [cb] Callback
       * @public
       */
      close(code, data, mask, cb) {
        let buf;
        if (code === void 0) {
          buf = EMPTY_BUFFER;
        } else if (typeof code !== "number" || !isValidStatusCode(code)) {
          throw new TypeError("First argument must be a valid error code number");
        } else if (data === void 0 || !data.length) {
          buf = Buffer.allocUnsafe(2);
          buf.writeUInt16BE(code, 0);
        } else {
          const length = Buffer.byteLength(data);
          if (length > 123) {
            throw new RangeError("The message must not be greater than 123 bytes");
          }
          buf = Buffer.allocUnsafe(2 + length);
          buf.writeUInt16BE(code, 0);
          if (typeof data === "string") {
            buf.write(data, 2);
          } else if (isUint8Array(data)) {
            buf.set(data, 2);
          } else {
            throw new TypeError("Second argument must be a string or a Uint8Array");
          }
        }
        const options = {
          [kByteLength]: buf.length,
          fin: true,
          generateMask: this._generateMask,
          mask,
          maskBuffer: this._maskBuffer,
          opcode: 8,
          readOnly: false,
          rsv1: false
        };
        if (this._state !== DEFAULT) {
          this.enqueue([this.dispatch, buf, false, options, cb]);
        } else {
          this.sendFrame(_Sender.frame(buf, options), cb);
        }
      }
      /**
       * Sends a ping message to the other peer.
       *
       * @param {*} data The message to send
       * @param {Boolean} [mask=false] Specifies whether or not to mask `data`
       * @param {Function} [cb] Callback
       * @public
       */
      ping(data, mask, cb) {
        let byteLength;
        let readOnly;
        if (typeof data === "string") {
          byteLength = Buffer.byteLength(data);
          readOnly = false;
        } else if (isBlob(data)) {
          byteLength = data.size;
          readOnly = false;
        } else {
          data = toBuffer(data);
          byteLength = data.length;
          readOnly = toBuffer.readOnly;
        }
        if (byteLength > 125) {
          throw new RangeError("The data size must not be greater than 125 bytes");
        }
        const options = {
          [kByteLength]: byteLength,
          fin: true,
          generateMask: this._generateMask,
          mask,
          maskBuffer: this._maskBuffer,
          opcode: 9,
          readOnly,
          rsv1: false
        };
        if (isBlob(data)) {
          if (this._state !== DEFAULT) {
            this.enqueue([this.getBlobData, data, false, options, cb]);
          } else {
            this.getBlobData(data, false, options, cb);
          }
        } else if (this._state !== DEFAULT) {
          this.enqueue([this.dispatch, data, false, options, cb]);
        } else {
          this.sendFrame(_Sender.frame(data, options), cb);
        }
      }
      /**
       * Sends a pong message to the other peer.
       *
       * @param {*} data The message to send
       * @param {Boolean} [mask=false] Specifies whether or not to mask `data`
       * @param {Function} [cb] Callback
       * @public
       */
      pong(data, mask, cb) {
        let byteLength;
        let readOnly;
        if (typeof data === "string") {
          byteLength = Buffer.byteLength(data);
          readOnly = false;
        } else if (isBlob(data)) {
          byteLength = data.size;
          readOnly = false;
        } else {
          data = toBuffer(data);
          byteLength = data.length;
          readOnly = toBuffer.readOnly;
        }
        if (byteLength > 125) {
          throw new RangeError("The data size must not be greater than 125 bytes");
        }
        const options = {
          [kByteLength]: byteLength,
          fin: true,
          generateMask: this._generateMask,
          mask,
          maskBuffer: this._maskBuffer,
          opcode: 10,
          readOnly,
          rsv1: false
        };
        if (isBlob(data)) {
          if (this._state !== DEFAULT) {
            this.enqueue([this.getBlobData, data, false, options, cb]);
          } else {
            this.getBlobData(data, false, options, cb);
          }
        } else if (this._state !== DEFAULT) {
          this.enqueue([this.dispatch, data, false, options, cb]);
        } else {
          this.sendFrame(_Sender.frame(data, options), cb);
        }
      }
      /**
       * Sends a data message to the other peer.
       *
       * @param {*} data The message to send
       * @param {Object} options Options object
       * @param {Boolean} [options.binary=false] Specifies whether `data` is binary
       *     or text
       * @param {Boolean} [options.compress=false] Specifies whether or not to
       *     compress `data`
       * @param {Boolean} [options.fin=false] Specifies whether the fragment is the
       *     last one
       * @param {Boolean} [options.mask=false] Specifies whether or not to mask
       *     `data`
       * @param {Function} [cb] Callback
       * @public
       */
      send(data, options, cb) {
        const perMessageDeflate = this._extensions[PerMessageDeflate2.extensionName];
        let opcode = options.binary ? 2 : 1;
        let rsv1 = options.compress;
        let byteLength;
        let readOnly;
        if (typeof data === "string") {
          byteLength = Buffer.byteLength(data);
          readOnly = false;
        } else if (isBlob(data)) {
          byteLength = data.size;
          readOnly = false;
        } else {
          data = toBuffer(data);
          byteLength = data.length;
          readOnly = toBuffer.readOnly;
        }
        if (this._firstFragment) {
          this._firstFragment = false;
          if (rsv1 && perMessageDeflate && perMessageDeflate.params[perMessageDeflate._isServer ? "server_no_context_takeover" : "client_no_context_takeover"]) {
            rsv1 = byteLength >= perMessageDeflate._threshold;
          }
          this._compress = rsv1;
        } else {
          rsv1 = false;
          opcode = 0;
        }
        if (options.fin) this._firstFragment = true;
        const opts = {
          [kByteLength]: byteLength,
          fin: options.fin,
          generateMask: this._generateMask,
          mask: options.mask,
          maskBuffer: this._maskBuffer,
          opcode,
          readOnly,
          rsv1
        };
        if (isBlob(data)) {
          if (this._state !== DEFAULT) {
            this.enqueue([this.getBlobData, data, this._compress, opts, cb]);
          } else {
            this.getBlobData(data, this._compress, opts, cb);
          }
        } else if (this._state !== DEFAULT) {
          this.enqueue([this.dispatch, data, this._compress, opts, cb]);
        } else {
          this.dispatch(data, this._compress, opts, cb);
        }
      }
      /**
       * Gets the contents of a blob as binary data.
       *
       * @param {Blob} blob The blob
       * @param {Boolean} [compress=false] Specifies whether or not to compress
       *     the data
       * @param {Object} options Options object
       * @param {Boolean} [options.fin=false] Specifies whether or not to set the
       *     FIN bit
       * @param {Function} [options.generateMask] The function used to generate the
       *     masking key
       * @param {Boolean} [options.mask=false] Specifies whether or not to mask
       *     `data`
       * @param {Buffer} [options.maskBuffer] The buffer used to store the masking
       *     key
       * @param {Number} options.opcode The opcode
       * @param {Boolean} [options.readOnly=false] Specifies whether `data` can be
       *     modified
       * @param {Boolean} [options.rsv1=false] Specifies whether or not to set the
       *     RSV1 bit
       * @param {Function} [cb] Callback
       * @private
       */
      getBlobData(blob, compress, options, cb) {
        this._bufferedBytes += options[kByteLength];
        this._state = GET_BLOB_DATA;
        blob.arrayBuffer().then((arrayBuffer) => {
          if (this._socket.destroyed) {
            const err = new Error(
              "The socket was closed while the blob was being read"
            );
            process.nextTick(callCallbacks, this, err, cb);
            return;
          }
          this._bufferedBytes -= options[kByteLength];
          const data = toBuffer(arrayBuffer);
          if (!compress) {
            this._state = DEFAULT;
            this.sendFrame(_Sender.frame(data, options), cb);
            this.dequeue();
          } else {
            this.dispatch(data, compress, options, cb);
          }
        }).catch((err) => {
          process.nextTick(onError, this, err, cb);
        });
      }
      /**
       * Dispatches a message.
       *
       * @param {(Buffer|String)} data The message to send
       * @param {Boolean} [compress=false] Specifies whether or not to compress
       *     `data`
       * @param {Object} options Options object
       * @param {Boolean} [options.fin=false] Specifies whether or not to set the
       *     FIN bit
       * @param {Function} [options.generateMask] The function used to generate the
       *     masking key
       * @param {Boolean} [options.mask=false] Specifies whether or not to mask
       *     `data`
       * @param {Buffer} [options.maskBuffer] The buffer used to store the masking
       *     key
       * @param {Number} options.opcode The opcode
       * @param {Boolean} [options.readOnly=false] Specifies whether `data` can be
       *     modified
       * @param {Boolean} [options.rsv1=false] Specifies whether or not to set the
       *     RSV1 bit
       * @param {Function} [cb] Callback
       * @private
       */
      dispatch(data, compress, options, cb) {
        if (!compress) {
          this.sendFrame(_Sender.frame(data, options), cb);
          return;
        }
        const perMessageDeflate = this._extensions[PerMessageDeflate2.extensionName];
        this._bufferedBytes += options[kByteLength];
        this._state = DEFLATING;
        perMessageDeflate.compress(data, options.fin, (_, buf) => {
          if (this._socket.destroyed) {
            const err = new Error(
              "The socket was closed while data was being compressed"
            );
            callCallbacks(this, err, cb);
            return;
          }
          this._bufferedBytes -= options[kByteLength];
          this._state = DEFAULT;
          options.readOnly = false;
          this.sendFrame(_Sender.frame(buf, options), cb);
          this.dequeue();
        });
      }
      /**
       * Executes queued send operations.
       *
       * @private
       */
      dequeue() {
        while (this._state === DEFAULT && this._queue.length) {
          const params = this._queue.shift();
          this._bufferedBytes -= params[3][kByteLength];
          Reflect.apply(params[0], this, params.slice(1));
        }
      }
      /**
       * Enqueues a send operation.
       *
       * @param {Array} params Send operation parameters.
       * @private
       */
      enqueue(params) {
        this._bufferedBytes += params[3][kByteLength];
        this._queue.push(params);
      }
      /**
       * Sends a frame.
       *
       * @param {(Buffer | String)[]} list The frame to send
       * @param {Function} [cb] Callback
       * @private
       */
      sendFrame(list3, cb) {
        if (list3.length === 2) {
          this._socket.cork();
          this._socket.write(list3[0]);
          this._socket.write(list3[1], cb);
          this._socket.uncork();
        } else {
          this._socket.write(list3[0], cb);
        }
      }
    };
    module.exports = Sender3;
    function callCallbacks(sender, err, cb) {
      if (typeof cb === "function") cb(err);
      for (let i = 0; i < sender._queue.length; i++) {
        const params = sender._queue[i];
        const callback = params[params.length - 1];
        if (typeof callback === "function") callback(err);
      }
    }
    function onError(sender, err, cb) {
      callCallbacks(sender, err, cb);
      sender.onerror(err);
    }
  }
});

// node_modules/ws/lib/event-target.js
var require_event_target = __commonJS({
  "node_modules/ws/lib/event-target.js"(exports, module) {
    "use strict";
    var { kForOnEventAttribute, kListener } = require_constants();
    var kCode = Symbol("kCode");
    var kData = Symbol("kData");
    var kError = Symbol("kError");
    var kMessage = Symbol("kMessage");
    var kReason = Symbol("kReason");
    var kTarget = Symbol("kTarget");
    var kType = Symbol("kType");
    var kWasClean = Symbol("kWasClean");
    var Event = class {
      /**
       * Create a new `Event`.
       *
       * @param {String} type The name of the event
       * @throws {TypeError} If the `type` argument is not specified
       */
      constructor(type) {
        this[kTarget] = null;
        this[kType] = type;
      }
      /**
       * @type {*}
       */
      get target() {
        return this[kTarget];
      }
      /**
       * @type {String}
       */
      get type() {
        return this[kType];
      }
    };
    Object.defineProperty(Event.prototype, "target", { enumerable: true });
    Object.defineProperty(Event.prototype, "type", { enumerable: true });
    var CloseEvent = class extends Event {
      /**
       * Create a new `CloseEvent`.
       *
       * @param {String} type The name of the event
       * @param {Object} [options] A dictionary object that allows for setting
       *     attributes via object members of the same name
       * @param {Number} [options.code=0] The status code explaining why the
       *     connection was closed
       * @param {String} [options.reason=''] A human-readable string explaining why
       *     the connection was closed
       * @param {Boolean} [options.wasClean=false] Indicates whether or not the
       *     connection was cleanly closed
       */
      constructor(type, options = {}) {
        super(type);
        this[kCode] = options.code === void 0 ? 0 : options.code;
        this[kReason] = options.reason === void 0 ? "" : options.reason;
        this[kWasClean] = options.wasClean === void 0 ? false : options.wasClean;
      }
      /**
       * @type {Number}
       */
      get code() {
        return this[kCode];
      }
      /**
       * @type {String}
       */
      get reason() {
        return this[kReason];
      }
      /**
       * @type {Boolean}
       */
      get wasClean() {
        return this[kWasClean];
      }
    };
    Object.defineProperty(CloseEvent.prototype, "code", { enumerable: true });
    Object.defineProperty(CloseEvent.prototype, "reason", { enumerable: true });
    Object.defineProperty(CloseEvent.prototype, "wasClean", { enumerable: true });
    var ErrorEvent = class extends Event {
      /**
       * Create a new `ErrorEvent`.
       *
       * @param {String} type The name of the event
       * @param {Object} [options] A dictionary object that allows for setting
       *     attributes via object members of the same name
       * @param {*} [options.error=null] The error that generated this event
       * @param {String} [options.message=''] The error message
       */
      constructor(type, options = {}) {
        super(type);
        this[kError] = options.error === void 0 ? null : options.error;
        this[kMessage] = options.message === void 0 ? "" : options.message;
      }
      /**
       * @type {*}
       */
      get error() {
        return this[kError];
      }
      /**
       * @type {String}
       */
      get message() {
        return this[kMessage];
      }
    };
    Object.defineProperty(ErrorEvent.prototype, "error", { enumerable: true });
    Object.defineProperty(ErrorEvent.prototype, "message", { enumerable: true });
    var MessageEvent = class extends Event {
      /**
       * Create a new `MessageEvent`.
       *
       * @param {String} type The name of the event
       * @param {Object} [options] A dictionary object that allows for setting
       *     attributes via object members of the same name
       * @param {*} [options.data=null] The message content
       */
      constructor(type, options = {}) {
        super(type);
        this[kData] = options.data === void 0 ? null : options.data;
      }
      /**
       * @type {*}
       */
      get data() {
        return this[kData];
      }
    };
    Object.defineProperty(MessageEvent.prototype, "data", { enumerable: true });
    var EventTarget = {
      /**
       * Register an event listener.
       *
       * @param {String} type A string representing the event type to listen for
       * @param {(Function|Object)} handler The listener to add
       * @param {Object} [options] An options object specifies characteristics about
       *     the event listener
       * @param {Boolean} [options.once=false] A `Boolean` indicating that the
       *     listener should be invoked at most once after being added. If `true`,
       *     the listener would be automatically removed when invoked.
       * @public
       */
      addEventListener(type, handler, options = {}) {
        for (const listener of this.listeners(type)) {
          if (!options[kForOnEventAttribute] && listener[kListener] === handler && !listener[kForOnEventAttribute]) {
            return;
          }
        }
        let wrapper;
        if (type === "message") {
          wrapper = function onMessage(data, isBinary) {
            const event = new MessageEvent("message", {
              data: isBinary ? data : data.toString()
            });
            event[kTarget] = this;
            callListener(handler, this, event);
          };
        } else if (type === "close") {
          wrapper = function onClose(code, message) {
            const event = new CloseEvent("close", {
              code,
              reason: message.toString(),
              wasClean: this._closeFrameReceived && this._closeFrameSent
            });
            event[kTarget] = this;
            callListener(handler, this, event);
          };
        } else if (type === "error") {
          wrapper = function onError(error) {
            const event = new ErrorEvent("error", {
              error,
              message: error.message
            });
            event[kTarget] = this;
            callListener(handler, this, event);
          };
        } else if (type === "open") {
          wrapper = function onOpen() {
            const event = new Event("open");
            event[kTarget] = this;
            callListener(handler, this, event);
          };
        } else {
          return;
        }
        wrapper[kForOnEventAttribute] = !!options[kForOnEventAttribute];
        wrapper[kListener] = handler;
        if (options.once) {
          this.once(type, wrapper);
        } else {
          this.on(type, wrapper);
        }
      },
      /**
       * Remove an event listener.
       *
       * @param {String} type A string representing the event type to remove
       * @param {(Function|Object)} handler The listener to remove
       * @public
       */
      removeEventListener(type, handler) {
        for (const listener of this.listeners(type)) {
          if (listener[kListener] === handler && !listener[kForOnEventAttribute]) {
            this.removeListener(type, listener);
            break;
          }
        }
      }
    };
    module.exports = {
      CloseEvent,
      ErrorEvent,
      Event,
      EventTarget,
      MessageEvent
    };
    function callListener(listener, thisArg, event) {
      if (typeof listener === "object" && listener.handleEvent) {
        listener.handleEvent.call(listener, event);
      } else {
        listener.call(thisArg, event);
      }
    }
  }
});

// node_modules/ws/lib/extension.js
var require_extension = __commonJS({
  "node_modules/ws/lib/extension.js"(exports, module) {
    "use strict";
    var { tokenChars } = require_validation();
    function push(dest, name, elem) {
      if (dest[name] === void 0) dest[name] = [elem];
      else dest[name].push(elem);
    }
    function parse(header2) {
      const offers = /* @__PURE__ */ Object.create(null);
      let params = /* @__PURE__ */ Object.create(null);
      let mustUnescape = false;
      let isEscaping = false;
      let inQuotes = false;
      let extensionName;
      let paramName;
      let start = -1;
      let code = -1;
      let end = -1;
      let i = 0;
      for (; i < header2.length; i++) {
        code = header2.charCodeAt(i);
        if (extensionName === void 0) {
          if (end === -1 && tokenChars[code] === 1) {
            if (start === -1) start = i;
          } else if (i !== 0 && (code === 32 || code === 9)) {
            if (end === -1 && start !== -1) end = i;
          } else if (code === 59 || code === 44) {
            if (start === -1) {
              throw new SyntaxError(`Unexpected character at index ${i}`);
            }
            if (end === -1) end = i;
            const name = header2.slice(start, end);
            if (code === 44) {
              push(offers, name, params);
              params = /* @__PURE__ */ Object.create(null);
            } else {
              extensionName = name;
            }
            start = end = -1;
          } else {
            throw new SyntaxError(`Unexpected character at index ${i}`);
          }
        } else if (paramName === void 0) {
          if (end === -1 && tokenChars[code] === 1) {
            if (start === -1) start = i;
          } else if (code === 32 || code === 9) {
            if (end === -1 && start !== -1) end = i;
          } else if (code === 59 || code === 44) {
            if (start === -1) {
              throw new SyntaxError(`Unexpected character at index ${i}`);
            }
            if (end === -1) end = i;
            push(params, header2.slice(start, end), true);
            if (code === 44) {
              push(offers, extensionName, params);
              params = /* @__PURE__ */ Object.create(null);
              extensionName = void 0;
            }
            start = end = -1;
          } else if (code === 61 && start !== -1 && end === -1) {
            paramName = header2.slice(start, i);
            start = end = -1;
          } else {
            throw new SyntaxError(`Unexpected character at index ${i}`);
          }
        } else {
          if (isEscaping) {
            if (tokenChars[code] !== 1) {
              throw new SyntaxError(`Unexpected character at index ${i}`);
            }
            if (start === -1) start = i;
            else if (!mustUnescape) mustUnescape = true;
            isEscaping = false;
          } else if (inQuotes) {
            if (tokenChars[code] === 1) {
              if (start === -1) start = i;
            } else if (code === 34 && start !== -1) {
              inQuotes = false;
              end = i;
            } else if (code === 92) {
              isEscaping = true;
            } else {
              throw new SyntaxError(`Unexpected character at index ${i}`);
            }
          } else if (code === 34 && header2.charCodeAt(i - 1) === 61) {
            inQuotes = true;
          } else if (end === -1 && tokenChars[code] === 1) {
            if (start === -1) start = i;
          } else if (start !== -1 && (code === 32 || code === 9)) {
            if (end === -1) end = i;
          } else if (code === 59 || code === 44) {
            if (start === -1) {
              throw new SyntaxError(`Unexpected character at index ${i}`);
            }
            if (end === -1) end = i;
            let value = header2.slice(start, end);
            if (mustUnescape) {
              value = value.replace(/\\/g, "");
              mustUnescape = false;
            }
            push(params, paramName, value);
            if (code === 44) {
              push(offers, extensionName, params);
              params = /* @__PURE__ */ Object.create(null);
              extensionName = void 0;
            }
            paramName = void 0;
            start = end = -1;
          } else {
            throw new SyntaxError(`Unexpected character at index ${i}`);
          }
        }
      }
      if (start === -1 || inQuotes || code === 32 || code === 9) {
        throw new SyntaxError("Unexpected end of input");
      }
      if (end === -1) end = i;
      const token = header2.slice(start, end);
      if (extensionName === void 0) {
        push(offers, token, params);
      } else {
        if (paramName === void 0) {
          push(params, token, true);
        } else if (mustUnescape) {
          push(params, paramName, token.replace(/\\/g, ""));
        } else {
          push(params, paramName, token);
        }
        push(offers, extensionName, params);
      }
      return offers;
    }
    function format(extensions) {
      return Object.keys(extensions).map((extension2) => {
        let configurations = extensions[extension2];
        if (!Array.isArray(configurations)) configurations = [configurations];
        return configurations.map((params) => {
          return [extension2].concat(
            Object.keys(params).map((k) => {
              let values = params[k];
              if (!Array.isArray(values)) values = [values];
              return values.map((v) => v === true ? k : `${k}=${v}`).join("; ");
            })
          ).join("; ");
        }).join(", ");
      }).join(", ");
    }
    module.exports = { format, parse };
  }
});

// node_modules/ws/lib/websocket.js
var require_websocket = __commonJS({
  "node_modules/ws/lib/websocket.js"(exports, module) {
    "use strict";
    var EventEmitter2 = __require("events");
    var https = __require("https");
    var http = __require("http");
    var net = __require("net");
    var querystring = __require("querystring");
    var tls = __require("tls");
    var { randomBytes: randomBytes4, createHash: createHash3 } = __require("crypto");
    var { Duplex, Readable: Readable3 } = __require("stream");
    var { URL: URL2 } = __require("url");
    var PerMessageDeflate2 = require_permessage_deflate();
    var Receiver2 = require_receiver();
    var Sender3 = require_sender();
    var { isBlob } = require_validation();
    var {
      BINARY_TYPES,
      CLOSE_TIMEOUT,
      EMPTY_BUFFER,
      GUID,
      kForOnEventAttribute,
      kListener,
      kStatusCode,
      kWebSocket,
      NOOP
    } = require_constants();
    var {
      EventTarget: { addEventListener, removeEventListener }
    } = require_event_target();
    var { format, parse } = require_extension();
    var { toBuffer } = require_buffer_util();
    var kAborted = Symbol("kAborted");
    var protocolVersions = [8, 13];
    var readyStates = ["CONNECTING", "OPEN", "CLOSING", "CLOSED"];
    var subprotocolRegex = /^[!#$%&'*+\-.0-9A-Z^_`|a-z~]+$/;
    var WebSocket2 = class _WebSocket extends EventEmitter2 {
      /**
       * Create a new `WebSocket`.
       *
       * @param {(String|URL)} address The URL to which to connect
       * @param {(String|String[])} [protocols] The subprotocols
       * @param {Object} [options] Connection options
       */
      constructor(address, protocols, options) {
        super();
        this._binaryType = BINARY_TYPES[0];
        this._closeCode = 1006;
        this._closeFrameReceived = false;
        this._closeFrameSent = false;
        this._closeMessage = EMPTY_BUFFER;
        this._closeTimer = null;
        this._errorEmitted = false;
        this._extensions = {};
        this._paused = false;
        this._protocol = "";
        this._readyState = _WebSocket.CONNECTING;
        this._receiver = null;
        this._sender = null;
        this._socket = null;
        if (address !== null) {
          this._bufferedAmount = 0;
          this._isServer = false;
          this._redirects = 0;
          if (protocols === void 0) {
            if (!options || options.protocols === void 0) {
              protocols = [];
            } else if (Array.isArray(options.protocols)) {
              protocols = options.protocols;
            } else {
              protocols = [options.protocols];
            }
          } else if (!Array.isArray(protocols)) {
            if (typeof protocols === "object" && protocols !== null) {
              options = protocols;
              if (options.protocols === void 0) {
                protocols = [];
              } else if (Array.isArray(options.protocols)) {
                protocols = options.protocols;
              } else {
                protocols = [options.protocols];
              }
            } else {
              protocols = [protocols];
            }
          }
          options = initAsClient(this, address, protocols, options);
        } else {
          this._isServer = true;
        }
        if (options.autoPong) {
          this._autoPong = true;
          this._autoPongComplete = () => autoPongComplete(this);
          this._pendingAutoPongs = 0;
          this._maxPendingAutoPongs = options.maxPendingAutoPongs | 0;
        }
        this._closeTimeout = options.closeTimeout;
      }
      /**
       * For historical reasons, the custom "nodebuffer" type is used by the default
       * instead of "blob".
       *
       * @type {String}
       */
      get binaryType() {
        return this._binaryType;
      }
      set binaryType(type) {
        if (!BINARY_TYPES.includes(type)) return;
        this._binaryType = type;
        if (this._receiver) this._receiver._binaryType = type;
      }
      /**
       * @type {Number}
       */
      get bufferedAmount() {
        if (!this._socket) return this._bufferedAmount;
        return this._socket._writableState.length + this._sender._bufferedBytes;
      }
      /**
       * @type {String}
       */
      get extensions() {
        return Object.keys(this._extensions).join();
      }
      /**
       * @type {Boolean}
       */
      get isPaused() {
        return this._paused;
      }
      /**
       * @type {Function}
       */
      /* istanbul ignore next */
      get onclose() {
        return null;
      }
      /**
       * @type {Function}
       */
      /* istanbul ignore next */
      get onerror() {
        return null;
      }
      /**
       * @type {Function}
       */
      /* istanbul ignore next */
      get onopen() {
        return null;
      }
      /**
       * @type {Function}
       */
      /* istanbul ignore next */
      get onmessage() {
        return null;
      }
      /**
       * @type {String}
       */
      get protocol() {
        return this._protocol;
      }
      /**
       * @type {Number}
       */
      get readyState() {
        return this._readyState;
      }
      /**
       * @type {String}
       */
      get url() {
        return this._url;
      }
      /**
       * Set up the socket and the internal resources.
       *
       * @param {Duplex} socket The network socket between the server and client
       * @param {Buffer} head The first packet of the upgraded stream
       * @param {Object} options Options object
       * @param {Boolean} [options.allowSynchronousEvents=false] Specifies whether
       *     any of the `'message'`, `'ping'`, and `'pong'` events can be emitted
       *     multiple times in the same tick
       * @param {Function} [options.generateMask] The function used to generate the
       *     masking key
       * @param {Number} [options.maxBufferedChunks=0] The maximum number of
       *     buffered data chunks
       * @param {Number} [options.maxFragments=0] The maximum number of message
       *     fragments
       * @param {Number} [options.maxPayload=0] The maximum allowed message size
       * @param {Boolean} [options.skipUTF8Validation=false] Specifies whether or
       *     not to skip UTF-8 validation for text and close messages
       * @private
       */
      setSocket(socket, head, options) {
        const receiver = new Receiver2({
          allowSynchronousEvents: options.allowSynchronousEvents,
          binaryType: this.binaryType,
          extensions: this._extensions,
          isServer: this._isServer,
          maxBufferedChunks: options.maxBufferedChunks,
          maxFragments: options.maxFragments,
          maxPayload: options.maxPayload,
          skipUTF8Validation: options.skipUTF8Validation
        });
        const sender = new Sender3(socket, this._extensions, options.generateMask);
        this._receiver = receiver;
        this._sender = sender;
        this._socket = socket;
        receiver[kWebSocket] = this;
        sender[kWebSocket] = this;
        socket[kWebSocket] = this;
        receiver.on("conclude", receiverOnConclude);
        receiver.on("drain", receiverOnDrain);
        receiver.on("error", receiverOnError);
        receiver.on("message", receiverOnMessage);
        receiver.on("ping", receiverOnPing);
        receiver.on("pong", receiverOnPong);
        sender.onerror = senderOnError;
        if (socket.setTimeout) socket.setTimeout(0);
        if (socket.setNoDelay) socket.setNoDelay();
        if (head.length > 0) socket.unshift(head);
        socket.on("close", socketOnClose);
        socket.on("data", socketOnData);
        socket.on("end", socketOnEnd);
        socket.on("error", socketOnError);
        this._readyState = _WebSocket.OPEN;
        this.emit("open");
      }
      /**
       * Emit the `'close'` event.
       *
       * @private
       */
      emitClose() {
        if (!this._socket) {
          this._readyState = _WebSocket.CLOSED;
          this.emit("close", this._closeCode, this._closeMessage);
          return;
        }
        if (this._extensions[PerMessageDeflate2.extensionName]) {
          this._extensions[PerMessageDeflate2.extensionName].cleanup();
        }
        this._receiver.removeAllListeners();
        this._readyState = _WebSocket.CLOSED;
        this.emit("close", this._closeCode, this._closeMessage);
      }
      /**
       * Start a closing handshake.
       *
       *          +----------+   +-----------+   +----------+
       *     - - -|ws.close()|-->|close frame|-->|ws.close()|- - -
       *    |     +----------+   +-----------+   +----------+     |
       *          +----------+   +-----------+         |
       * CLOSING  |ws.close()|<--|close frame|<--+-----+       CLOSING
       *          +----------+   +-----------+   |
       *    |           |                        |   +---+        |
       *                +------------------------+-->|fin| - - - -
       *    |         +---+                      |   +---+
       *     - - - - -|fin|<---------------------+
       *              +---+
       *
       * @param {Number} [code] Status code explaining why the connection is closing
       * @param {(String|Buffer)} [data] The reason why the connection is
       *     closing
       * @public
       */
      close(code, data) {
        if (this.readyState === _WebSocket.CLOSED) return;
        if (this.readyState === _WebSocket.CONNECTING) {
          const msg = "WebSocket was closed before the connection was established";
          abortHandshake(this, this._req, msg);
          return;
        }
        if (this.readyState === _WebSocket.CLOSING) {
          if (this._closeFrameSent && (this._closeFrameReceived || this._receiver._writableState.errorEmitted)) {
            this._socket.end();
          }
          return;
        }
        this._sender.close(code, data, !this._isServer, (err) => {
          if (err) return;
          this._closeFrameSent = true;
          if (this._closeFrameReceived || this._receiver._writableState.errorEmitted) {
            this._socket.end();
          }
        });
        this._readyState = _WebSocket.CLOSING;
        setCloseTimer(this);
      }
      /**
       * Pause the socket.
       *
       * @public
       */
      pause() {
        if (this.readyState === _WebSocket.CONNECTING || this.readyState === _WebSocket.CLOSED) {
          return;
        }
        this._paused = true;
        this._socket.pause();
      }
      /**
       * Send a ping.
       *
       * @param {*} [data] The data to send
       * @param {Boolean} [mask] Indicates whether or not to mask `data`
       * @param {Function} [cb] Callback which is executed when the ping is sent
       * @public
       */
      ping(data, mask, cb) {
        if (this.readyState === _WebSocket.CONNECTING) {
          throw new Error("WebSocket is not open: readyState 0 (CONNECTING)");
        }
        if (typeof data === "function") {
          cb = data;
          data = mask = void 0;
        } else if (typeof mask === "function") {
          cb = mask;
          mask = void 0;
        }
        if (typeof data === "number") data = data.toString();
        if (this.readyState !== _WebSocket.OPEN) {
          sendAfterClose(this, data, cb);
          return;
        }
        if (mask === void 0) mask = !this._isServer;
        this._sender.ping(data || EMPTY_BUFFER, mask, cb);
      }
      /**
       * Send a pong.
       *
       * @param {*} [data] The data to send
       * @param {Boolean} [mask] Indicates whether or not to mask `data`
       * @param {Function} [cb] Callback which is executed when the pong is sent
       * @public
       */
      pong(data, mask, cb) {
        if (this.readyState === _WebSocket.CONNECTING) {
          throw new Error("WebSocket is not open: readyState 0 (CONNECTING)");
        }
        if (typeof data === "function") {
          cb = data;
          data = mask = void 0;
        } else if (typeof mask === "function") {
          cb = mask;
          mask = void 0;
        }
        if (typeof data === "number") data = data.toString();
        if (this.readyState !== _WebSocket.OPEN) {
          sendAfterClose(this, data, cb);
          return;
        }
        if (mask === void 0) mask = !this._isServer;
        this._sender.pong(data || EMPTY_BUFFER, mask, cb);
      }
      /**
       * Resume the socket.
       *
       * @public
       */
      resume() {
        if (this.readyState === _WebSocket.CONNECTING || this.readyState === _WebSocket.CLOSED) {
          return;
        }
        this._paused = false;
        if (!this._receiver._writableState.needDrain) this._socket.resume();
      }
      /**
       * Send a data message.
       *
       * @param {*} data The message to send
       * @param {Object} [options] Options object
       * @param {Boolean} [options.binary] Specifies whether `data` is binary or
       *     text
       * @param {Boolean} [options.compress] Specifies whether or not to compress
       *     `data`
       * @param {Boolean} [options.fin=true] Specifies whether the fragment is the
       *     last one
       * @param {Boolean} [options.mask] Specifies whether or not to mask `data`
       * @param {Function} [cb] Callback which is executed when data is written out
       * @public
       */
      send(data, options, cb) {
        if (this.readyState === _WebSocket.CONNECTING) {
          throw new Error("WebSocket is not open: readyState 0 (CONNECTING)");
        }
        if (typeof options === "function") {
          cb = options;
          options = {};
        }
        if (typeof data === "number") data = data.toString();
        if (this.readyState !== _WebSocket.OPEN) {
          sendAfterClose(this, data, cb);
          return;
        }
        const opts = {
          binary: typeof data !== "string",
          mask: !this._isServer,
          compress: true,
          fin: true,
          ...options
        };
        if (!this._extensions[PerMessageDeflate2.extensionName]) {
          opts.compress = false;
        }
        this._sender.send(data || EMPTY_BUFFER, opts, cb);
      }
      /**
       * Forcibly close the connection.
       *
       * @public
       */
      terminate() {
        if (this.readyState === _WebSocket.CLOSED) return;
        if (this.readyState === _WebSocket.CONNECTING) {
          const msg = "WebSocket was closed before the connection was established";
          abortHandshake(this, this._req, msg);
          return;
        }
        if (this._socket) {
          this._readyState = _WebSocket.CLOSING;
          this._socket.destroy();
        }
      }
    };
    Object.defineProperty(WebSocket2, "CONNECTING", {
      enumerable: true,
      value: readyStates.indexOf("CONNECTING")
    });
    Object.defineProperty(WebSocket2.prototype, "CONNECTING", {
      enumerable: true,
      value: readyStates.indexOf("CONNECTING")
    });
    Object.defineProperty(WebSocket2, "OPEN", {
      enumerable: true,
      value: readyStates.indexOf("OPEN")
    });
    Object.defineProperty(WebSocket2.prototype, "OPEN", {
      enumerable: true,
      value: readyStates.indexOf("OPEN")
    });
    Object.defineProperty(WebSocket2, "CLOSING", {
      enumerable: true,
      value: readyStates.indexOf("CLOSING")
    });
    Object.defineProperty(WebSocket2.prototype, "CLOSING", {
      enumerable: true,
      value: readyStates.indexOf("CLOSING")
    });
    Object.defineProperty(WebSocket2, "CLOSED", {
      enumerable: true,
      value: readyStates.indexOf("CLOSED")
    });
    Object.defineProperty(WebSocket2.prototype, "CLOSED", {
      enumerable: true,
      value: readyStates.indexOf("CLOSED")
    });
    [
      "binaryType",
      "bufferedAmount",
      "extensions",
      "isPaused",
      "protocol",
      "readyState",
      "url"
    ].forEach((property) => {
      Object.defineProperty(WebSocket2.prototype, property, { enumerable: true });
    });
    ["open", "error", "close", "message"].forEach((method) => {
      Object.defineProperty(WebSocket2.prototype, `on${method}`, {
        enumerable: true,
        get() {
          for (const listener of this.listeners(method)) {
            if (listener[kForOnEventAttribute]) return listener[kListener];
          }
          return null;
        },
        set(handler) {
          for (const listener of this.listeners(method)) {
            if (listener[kForOnEventAttribute]) {
              this.removeListener(method, listener);
              break;
            }
          }
          if (typeof handler !== "function") return;
          this.addEventListener(method, handler, {
            [kForOnEventAttribute]: true
          });
        }
      });
    });
    WebSocket2.prototype.addEventListener = addEventListener;
    WebSocket2.prototype.removeEventListener = removeEventListener;
    module.exports = WebSocket2;
    function initAsClient(websocket, address, protocols, options) {
      const opts = {
        allowSynchronousEvents: true,
        autoPong: true,
        closeTimeout: CLOSE_TIMEOUT,
        protocolVersion: protocolVersions[1],
        maxBufferedChunks: 256 * 1024,
        maxFragments: 16 * 1024,
        maxPayload: 100 * 1024 * 1024,
        maxPendingAutoPongs: 60,
        skipUTF8Validation: false,
        perMessageDeflate: true,
        followRedirects: false,
        maxRedirects: 10,
        ...options,
        socketPath: void 0,
        hostname: void 0,
        protocol: void 0,
        protocols: void 0,
        timeout: void 0,
        method: "GET",
        host: void 0,
        path: void 0,
        port: void 0
      };
      if (!protocolVersions.includes(opts.protocolVersion)) {
        throw new RangeError(
          `Unsupported protocol version: ${opts.protocolVersion} (supported versions: ${protocolVersions.join(", ")})`
        );
      }
      let parsedUrl;
      if (address instanceof URL2) {
        parsedUrl = address;
      } else {
        try {
          parsedUrl = new URL2(address);
        } catch {
          throw new SyntaxError(`Invalid URL: ${address}`);
        }
      }
      if (parsedUrl.protocol === "http:" || parsedUrl.protocol === "https:") {
        parsedUrl = new URL2(parsedUrl);
        parsedUrl.protocol = parsedUrl.protocol === "http:" ? "ws:" : "wss:";
      }
      websocket._url = parsedUrl.href;
      const isSecure = parsedUrl.protocol === "wss:";
      const isIpcUrl = parsedUrl.protocol === "ws+unix:";
      let invalidUrlMessage;
      if (parsedUrl.protocol !== "ws:" && !isSecure && !isIpcUrl) {
        invalidUrlMessage = `The URL's protocol must be one of "ws:", "wss:", "http:", "https:", or "ws+unix:"`;
      } else if (isIpcUrl && !parsedUrl.pathname) {
        invalidUrlMessage = "The URL's pathname is empty";
      } else if (parsedUrl.hash) {
        invalidUrlMessage = "The URL contains a fragment identifier";
      }
      if (invalidUrlMessage) {
        const err = new SyntaxError(invalidUrlMessage);
        if (websocket._redirects === 0) {
          throw err;
        } else {
          emitErrorAndClose(websocket, err);
          return;
        }
      }
      const defaultPort = isSecure ? 443 : 80;
      const key3 = randomBytes4(16).toString("base64");
      const request = isSecure ? https.request : http.request;
      const protocolSet = /* @__PURE__ */ new Set();
      let perMessageDeflate;
      opts.createConnection = opts.createConnection || (isSecure ? tlsConnect : netConnect);
      opts.defaultPort = opts.defaultPort || defaultPort;
      opts.port = parsedUrl.port || defaultPort;
      opts.host = parsedUrl.hostname.startsWith("[") ? parsedUrl.hostname.slice(1, -1) : parsedUrl.hostname;
      opts.headers = {
        ...opts.headers,
        "Sec-WebSocket-Version": opts.protocolVersion,
        "Sec-WebSocket-Key": key3,
        Connection: "Upgrade",
        Upgrade: "websocket"
      };
      opts.path = parsedUrl.pathname + parsedUrl.search;
      opts.timeout = opts.handshakeTimeout;
      if (opts.perMessageDeflate) {
        perMessageDeflate = new PerMessageDeflate2({
          ...opts.perMessageDeflate,
          isServer: false,
          maxPayload: opts.maxPayload
        });
        opts.headers["Sec-WebSocket-Extensions"] = format({
          [PerMessageDeflate2.extensionName]: perMessageDeflate.offer()
        });
      }
      if (protocols.length) {
        for (const protocol of protocols) {
          if (typeof protocol !== "string" || !subprotocolRegex.test(protocol) || protocolSet.has(protocol)) {
            throw new SyntaxError(
              "An invalid or duplicated subprotocol was specified"
            );
          }
          protocolSet.add(protocol);
        }
        opts.headers["Sec-WebSocket-Protocol"] = protocols.join(",");
      }
      if (opts.origin) {
        if (opts.protocolVersion < 13) {
          opts.headers["Sec-WebSocket-Origin"] = opts.origin;
        } else {
          opts.headers.Origin = opts.origin;
        }
      }
      if (parsedUrl.username || parsedUrl.password) {
        const username = querystring.unescape(parsedUrl.username);
        const password = querystring.unescape(parsedUrl.password);
        opts.auth = `${username}:${password}`;
      }
      if (isIpcUrl) {
        const i = opts.path.indexOf(":");
        if (i === -1) {
          opts.socketPath = opts.path;
          opts.path = "";
        } else {
          opts.socketPath = opts.path.slice(0, i);
          opts.path = opts.path.slice(i + 1);
        }
      }
      let req;
      if (opts.followRedirects) {
        if (websocket._redirects === 0) {
          websocket._originalIpc = isIpcUrl;
          websocket._originalSecure = isSecure;
          websocket._originalHostOrSocketPath = isIpcUrl ? opts.socketPath : parsedUrl.host;
          const headers = options && options.headers;
          options = { ...options, headers: {} };
          if (headers) {
            for (const [key4, value] of Object.entries(headers)) {
              options.headers[key4.toLowerCase()] = value;
            }
          }
        } else if (websocket.listenerCount("redirect") === 0) {
          const isSameHost = isIpcUrl ? websocket._originalIpc ? opts.socketPath === websocket._originalHostOrSocketPath : false : websocket._originalIpc ? false : parsedUrl.host === websocket._originalHostOrSocketPath;
          if (!isSameHost || websocket._originalSecure && !isSecure) {
            delete opts.headers.authorization;
            delete opts.headers.cookie;
            if (!isSameHost) delete opts.headers.host;
            opts.auth = void 0;
          }
        }
        if (opts.auth && !options.headers.authorization) {
          options.headers.authorization = "Basic " + Buffer.from(opts.auth).toString("base64");
        }
        try {
          req = websocket._req = request(opts);
        } catch (err) {
          if (websocket._redirects === 0) throw err;
          emitErrorAndClose(websocket, err);
          return;
        }
        if (websocket._redirects) {
          websocket.emit("redirect", websocket.url, req);
        }
      } else {
        req = websocket._req = request(opts);
      }
      if (opts.timeout) {
        req.on("timeout", () => {
          abortHandshake(websocket, req, "Opening handshake has timed out");
        });
      }
      req.on("error", (err) => {
        if (req === null || req[kAborted]) return;
        req = websocket._req = null;
        emitErrorAndClose(websocket, err);
      });
      req.on("response", (res) => {
        const location = res.headers.location;
        const statusCode = res.statusCode;
        if (location && opts.followRedirects && statusCode >= 300 && statusCode < 400) {
          if (++websocket._redirects > opts.maxRedirects) {
            abortHandshake(websocket, req, "Maximum redirects exceeded");
            return;
          }
          req.abort();
          let addr;
          try {
            addr = new URL2(location, address);
          } catch (e) {
            const err = new SyntaxError(`Invalid URL: ${location}`);
            emitErrorAndClose(websocket, err);
            return;
          }
          initAsClient(websocket, addr, protocols, options);
        } else if (!websocket.emit("unexpected-response", req, res)) {
          abortHandshake(
            websocket,
            req,
            `Unexpected server response: ${res.statusCode}`
          );
        }
      });
      req.on("upgrade", (res, socket, head) => {
        websocket.emit("upgrade", res);
        if (websocket.readyState !== WebSocket2.CONNECTING) return;
        req = websocket._req = null;
        const upgrade = res.headers.upgrade;
        if (upgrade === void 0 || upgrade.toLowerCase() !== "websocket") {
          abortHandshake(websocket, socket, "Invalid Upgrade header");
          return;
        }
        const digest = createHash3("sha1").update(key3 + GUID).digest("base64");
        if (res.headers["sec-websocket-accept"] !== digest) {
          abortHandshake(websocket, socket, "Invalid Sec-WebSocket-Accept header");
          return;
        }
        const serverProt = res.headers["sec-websocket-protocol"];
        let protError;
        if (serverProt !== void 0) {
          if (!protocolSet.size) {
            protError = "Server sent a subprotocol but none was requested";
          } else if (!protocolSet.has(serverProt)) {
            protError = "Server sent an invalid subprotocol";
          }
        } else if (protocolSet.size) {
          protError = "Server sent no subprotocol";
        }
        if (protError) {
          abortHandshake(websocket, socket, protError);
          return;
        }
        if (serverProt) websocket._protocol = serverProt;
        const secWebSocketExtensions = res.headers["sec-websocket-extensions"];
        if (secWebSocketExtensions !== void 0) {
          if (!perMessageDeflate) {
            const message = "Server sent a Sec-WebSocket-Extensions header but no extension was requested";
            abortHandshake(websocket, socket, message);
            return;
          }
          let extensions;
          try {
            extensions = parse(secWebSocketExtensions);
          } catch (err) {
            const message = "Invalid Sec-WebSocket-Extensions header";
            abortHandshake(websocket, socket, message);
            return;
          }
          const extensionNames = Object.keys(extensions);
          if (extensionNames.length !== 1 || extensionNames[0] !== PerMessageDeflate2.extensionName) {
            const message = "Server indicated an extension that was not requested";
            abortHandshake(websocket, socket, message);
            return;
          }
          try {
            perMessageDeflate.accept(extensions[PerMessageDeflate2.extensionName]);
          } catch (err) {
            const message = "Invalid Sec-WebSocket-Extensions header";
            abortHandshake(websocket, socket, message);
            return;
          }
          websocket._extensions[PerMessageDeflate2.extensionName] = perMessageDeflate;
        }
        websocket.setSocket(socket, head, {
          allowSynchronousEvents: opts.allowSynchronousEvents,
          generateMask: opts.generateMask,
          maxBufferedChunks: opts.maxBufferedChunks,
          maxFragments: opts.maxFragments,
          maxPayload: opts.maxPayload,
          skipUTF8Validation: opts.skipUTF8Validation
        });
      });
      if (opts.finishRequest) {
        opts.finishRequest(req, websocket);
      } else {
        req.end();
      }
      return opts;
    }
    function emitErrorAndClose(websocket, err) {
      websocket._readyState = WebSocket2.CLOSING;
      websocket._errorEmitted = true;
      websocket.emit("error", err);
      websocket.emitClose();
    }
    function netConnect(options) {
      options.path = options.socketPath;
      return net.connect(options);
    }
    function tlsConnect(options) {
      options.path = void 0;
      if (!options.servername && options.servername !== "") {
        options.servername = net.isIP(options.host) ? "" : options.host;
      }
      return tls.connect(options);
    }
    function abortHandshake(websocket, stream, message) {
      websocket._readyState = WebSocket2.CLOSING;
      const err = new Error(message);
      Error.captureStackTrace(err, abortHandshake);
      if (stream.setHeader) {
        stream[kAborted] = true;
        stream.abort();
        if (stream.socket && !stream.socket.destroyed) {
          stream.socket.destroy();
        }
        process.nextTick(emitErrorAndClose, websocket, err);
      } else {
        stream.destroy(err);
        stream.once("error", websocket.emit.bind(websocket, "error"));
        stream.once("close", websocket.emitClose.bind(websocket));
      }
    }
    function sendAfterClose(websocket, data, cb) {
      if (data) {
        const length = isBlob(data) ? data.size : toBuffer(data).length;
        if (websocket._socket) websocket._sender._bufferedBytes += length;
        else websocket._bufferedAmount += length;
      }
      if (cb) {
        const err = new Error(
          `WebSocket is not open: readyState ${websocket.readyState} (${readyStates[websocket.readyState]})`
        );
        process.nextTick(cb, err);
      }
    }
    function receiverOnConclude(code, reason) {
      const websocket = this[kWebSocket];
      websocket._closeFrameReceived = true;
      websocket._closeCode = code;
      if (reason.length === 0) {
        websocket._closeMessage = EMPTY_BUFFER;
      } else {
        websocket._closeMessage = Buffer.allocUnsafeSlow(reason.length);
        websocket._closeMessage.set(reason);
      }
      if (websocket._socket[kWebSocket] === void 0) return;
      websocket._socket.removeListener("data", socketOnData);
      process.nextTick(resume, websocket._socket);
      if (code === 1005) websocket.close();
      else websocket.close(code, reason);
    }
    function receiverOnDrain() {
      const websocket = this[kWebSocket];
      if (!websocket.isPaused) websocket._socket.resume();
    }
    function receiverOnError(err) {
      const websocket = this[kWebSocket];
      if (websocket._socket[kWebSocket] !== void 0) {
        websocket._socket.removeListener("data", socketOnData);
        process.nextTick(resume, websocket._socket);
        websocket.close(err[kStatusCode]);
      }
      if (!websocket._errorEmitted) {
        websocket._errorEmitted = true;
        websocket.emit("error", err);
      }
    }
    function receiverOnFinish() {
      this[kWebSocket].emitClose();
    }
    function receiverOnMessage(data, isBinary) {
      this[kWebSocket].emit("message", data, isBinary);
    }
    function receiverOnPing(data) {
      const websocket = this[kWebSocket];
      if (websocket._autoPong && websocket.readyState === WebSocket2.OPEN) {
        if (websocket._maxPendingAutoPongs > 0 && websocket._pendingAutoPongs >= websocket._maxPendingAutoPongs) {
          websocket.terminate();
        } else {
          websocket._pendingAutoPongs++;
          websocket.pong(data, !this._isServer, websocket._autoPongComplete);
        }
      }
      websocket.emit("ping", data);
    }
    function autoPongComplete(websocket) {
      websocket._pendingAutoPongs--;
    }
    function receiverOnPong(data) {
      this[kWebSocket].emit("pong", data);
    }
    function resume(stream) {
      stream.resume();
    }
    function senderOnError(err) {
      const websocket = this[kWebSocket];
      if (websocket.readyState === WebSocket2.CLOSED) return;
      if (websocket.readyState === WebSocket2.OPEN) {
        websocket._readyState = WebSocket2.CLOSING;
        setCloseTimer(websocket);
      }
      this._socket.end();
      if (!websocket._errorEmitted) {
        websocket._errorEmitted = true;
        websocket.emit("error", err);
      }
    }
    function setCloseTimer(websocket) {
      websocket._closeTimer = setTimeout(
        websocket._socket.destroy.bind(websocket._socket),
        websocket._closeTimeout
      );
    }
    function socketOnClose() {
      const websocket = this[kWebSocket];
      this.removeListener("close", socketOnClose);
      this.removeListener("data", socketOnData);
      this.removeListener("end", socketOnEnd);
      websocket._readyState = WebSocket2.CLOSING;
      if (!this._readableState.endEmitted && !websocket._closeFrameReceived && !websocket._receiver._writableState.errorEmitted && this._readableState.length !== 0) {
        const chunk = this.read(this._readableState.length);
        websocket._receiver.write(chunk);
      }
      websocket._receiver.end();
      this[kWebSocket] = void 0;
      clearTimeout(websocket._closeTimer);
      if (websocket._receiver._writableState.finished || websocket._receiver._writableState.errorEmitted) {
        websocket.emitClose();
      } else {
        websocket._receiver.on("error", receiverOnFinish);
        websocket._receiver.on("finish", receiverOnFinish);
      }
    }
    function socketOnData(chunk) {
      if (!this[kWebSocket]._receiver.write(chunk)) {
        this.pause();
      }
    }
    function socketOnEnd() {
      const websocket = this[kWebSocket];
      websocket._readyState = WebSocket2.CLOSING;
      websocket._receiver.end();
      this.end();
    }
    function socketOnError() {
      const websocket = this[kWebSocket];
      this.removeListener("error", socketOnError);
      this.on("error", NOOP);
      if (websocket) {
        websocket._readyState = WebSocket2.CLOSING;
        this.destroy();
      }
    }
  }
});

// node_modules/ws/lib/stream.js
var require_stream = __commonJS({
  "node_modules/ws/lib/stream.js"(exports, module) {
    "use strict";
    var WebSocket2 = require_websocket();
    var { Duplex } = __require("stream");
    function emitClose(stream) {
      stream.emit("close");
    }
    function duplexOnEnd() {
      if (!this.destroyed && this._writableState.finished) {
        this.destroy();
      }
    }
    function duplexOnError(err) {
      this.removeListener("error", duplexOnError);
      this.destroy();
      if (this.listenerCount("error") === 0) {
        this.emit("error", err);
      }
    }
    function createWebSocketStream2(ws, options) {
      let terminateOnDestroy = true;
      const duplex = new Duplex({
        ...options,
        autoDestroy: false,
        emitClose: false,
        objectMode: false,
        writableObjectMode: false
      });
      ws.on("message", function message(msg, isBinary) {
        const data = !isBinary && duplex._readableState.objectMode ? msg.toString() : msg;
        if (!duplex.push(data)) ws.pause();
      });
      ws.once("error", function error(err) {
        if (duplex.destroyed) return;
        terminateOnDestroy = false;
        duplex.destroy(err);
      });
      ws.once("close", function close() {
        if (duplex.destroyed) return;
        duplex.push(null);
      });
      duplex._destroy = function(err, callback) {
        if (ws.readyState === ws.CLOSED) {
          callback(err);
          process.nextTick(emitClose, duplex);
          return;
        }
        let called = false;
        ws.once("error", function error(err2) {
          called = true;
          callback(err2);
        });
        ws.once("close", function close() {
          if (!called) callback(err);
          process.nextTick(emitClose, duplex);
        });
        if (terminateOnDestroy) ws.terminate();
      };
      duplex._final = function(callback) {
        if (ws.readyState === ws.CONNECTING) {
          ws.once("open", function open5() {
            duplex._final(callback);
          });
          return;
        }
        if (ws._socket === null) return;
        if (ws._socket._writableState.finished) {
          callback();
          if (duplex._readableState.endEmitted) duplex.destroy();
        } else {
          ws._socket.once("finish", function finish() {
            callback();
          });
          ws.close();
        }
      };
      duplex._read = function() {
        if (ws.isPaused) ws.resume();
      };
      duplex._write = function(chunk, encoding, callback) {
        if (ws.readyState === ws.CONNECTING) {
          ws.once("open", function open5() {
            duplex._write(chunk, encoding, callback);
          });
          return;
        }
        ws.send(chunk, callback);
      };
      duplex.on("end", duplexOnEnd);
      duplex.on("error", duplexOnError);
      return duplex;
    }
    module.exports = createWebSocketStream2;
  }
});

// node_modules/ws/lib/subprotocol.js
var require_subprotocol = __commonJS({
  "node_modules/ws/lib/subprotocol.js"(exports, module) {
    "use strict";
    var { tokenChars } = require_validation();
    function parse(header2) {
      const protocols = /* @__PURE__ */ new Set();
      let start = -1;
      let end = -1;
      let i = 0;
      for (i; i < header2.length; i++) {
        const code = header2.charCodeAt(i);
        if (end === -1 && tokenChars[code] === 1) {
          if (start === -1) start = i;
        } else if (i !== 0 && (code === 32 || code === 9)) {
          if (end === -1 && start !== -1) end = i;
        } else if (code === 44) {
          if (start === -1) {
            throw new SyntaxError(`Unexpected character at index ${i}`);
          }
          if (end === -1) end = i;
          const protocol2 = header2.slice(start, end);
          if (protocols.has(protocol2)) {
            throw new SyntaxError(`The "${protocol2}" subprotocol is duplicated`);
          }
          protocols.add(protocol2);
          start = end = -1;
        } else {
          throw new SyntaxError(`Unexpected character at index ${i}`);
        }
      }
      if (start === -1 || end !== -1) {
        throw new SyntaxError("Unexpected end of input");
      }
      const protocol = header2.slice(start, i);
      if (protocols.has(protocol)) {
        throw new SyntaxError(`The "${protocol}" subprotocol is duplicated`);
      }
      protocols.add(protocol);
      return protocols;
    }
    module.exports = { parse };
  }
});

// node_modules/ws/lib/websocket-server.js
var require_websocket_server = __commonJS({
  "node_modules/ws/lib/websocket-server.js"(exports, module) {
    "use strict";
    var EventEmitter2 = __require("events");
    var http = __require("http");
    var { Duplex } = __require("stream");
    var { createHash: createHash3 } = __require("crypto");
    var extension2 = require_extension();
    var PerMessageDeflate2 = require_permessage_deflate();
    var subprotocol2 = require_subprotocol();
    var WebSocket2 = require_websocket();
    var { CLOSE_TIMEOUT, GUID, kWebSocket } = require_constants();
    var keyRegex = /^[+/0-9A-Za-z]{22}==$/;
    var RUNNING = 0;
    var CLOSING = 1;
    var CLOSED = 2;
    var WebSocketServer2 = class extends EventEmitter2 {
      /**
       * Create a `WebSocketServer` instance.
       *
       * @param {Object} options Configuration options
       * @param {Boolean} [options.allowSynchronousEvents=true] Specifies whether
       *     any of the `'message'`, `'ping'`, and `'pong'` events can be emitted
       *     multiple times in the same tick
       * @param {Boolean} [options.autoPong=true] Specifies whether or not to
       *     automatically send a pong in response to a ping
       * @param {Number} [options.backlog=511] The maximum length of the queue of
       *     pending connections
       * @param {Boolean} [options.clientTracking=true] Specifies whether or not to
       *     track clients
       * @param {Number} [options.closeTimeout=30000] Duration in milliseconds to
       *     wait for the closing handshake to finish after `websocket.close()` is
       *     called
       * @param {Function} [options.handleProtocols] A hook to handle protocols
       * @param {String} [options.host] The hostname where to bind the server
       * @param {Number} [options.maxBufferedChunks=262144] The maximum number of
       *     buffered data chunks
       * @param {Number} [options.maxFragments=16384] The maximum number of message
       *     fragments
       * @param {Number} [options.maxPayload=104857600] The maximum allowed message
       *     size
       * @param {Number} [options.maxPendingAutoPongs=60] The maximum number of
       *     pending automatic pongs
       * @param {Boolean} [options.noServer=false] Enable no server mode
       * @param {String} [options.path] Accept only connections matching this path
       * @param {(Boolean|Object)} [options.perMessageDeflate=false] Enable/disable
       *     permessage-deflate
       * @param {Number} [options.port] The port where to bind the server
       * @param {(http.Server|https.Server)} [options.server] A pre-created HTTP/S
       *     server to use
       * @param {Boolean} [options.skipUTF8Validation=false] Specifies whether or
       *     not to skip UTF-8 validation for text and close messages
       * @param {Function} [options.verifyClient] A hook to reject connections
       * @param {Function} [options.WebSocket=WebSocket] Specifies the `WebSocket`
       *     class to use. It must be the `WebSocket` class or class that extends it
       * @param {Function} [callback] A listener for the `listening` event
       */
      constructor(options, callback) {
        super();
        options = {
          allowSynchronousEvents: true,
          autoPong: true,
          maxBufferedChunks: 256 * 1024,
          maxFragments: 16 * 1024,
          maxPayload: 100 * 1024 * 1024,
          maxPendingAutoPongs: 60,
          skipUTF8Validation: false,
          perMessageDeflate: false,
          handleProtocols: null,
          clientTracking: true,
          closeTimeout: CLOSE_TIMEOUT,
          verifyClient: null,
          noServer: false,
          backlog: null,
          // use default (511 as implemented in net.js)
          server: null,
          host: null,
          path: null,
          port: null,
          WebSocket: WebSocket2,
          ...options
        };
        if (options.port == null && !options.server && !options.noServer || options.port != null && (options.server || options.noServer) || options.server && options.noServer) {
          throw new TypeError(
            'One and only one of the "port", "server", or "noServer" options must be specified'
          );
        }
        if (options.port != null) {
          this._server = http.createServer((req, res) => {
            const body = http.STATUS_CODES[426];
            res.writeHead(426, {
              "Content-Length": body.length,
              "Content-Type": "text/plain"
            });
            res.end(body);
          });
          this._server.listen(
            options.port,
            options.host,
            options.backlog,
            callback
          );
        } else if (options.server) {
          this._server = options.server;
        }
        if (this._server) {
          const emitConnection = this.emit.bind(this, "connection");
          this._removeListeners = addListeners(this._server, {
            listening: this.emit.bind(this, "listening"),
            error: this.emit.bind(this, "error"),
            upgrade: (req, socket, head) => {
              this.handleUpgrade(req, socket, head, emitConnection);
            }
          });
        }
        if (options.perMessageDeflate === true) options.perMessageDeflate = {};
        if (options.clientTracking) {
          this.clients = /* @__PURE__ */ new Set();
          this._shouldEmitClose = false;
        }
        this.options = options;
        this._state = RUNNING;
      }
      /**
       * Returns the bound address, the address family name, and port of the server
       * as reported by the operating system if listening on an IP socket.
       * If the server is listening on a pipe or UNIX domain socket, the name is
       * returned as a string.
       *
       * @return {(Object|String|null)} The address of the server
       * @public
       */
      address() {
        if (this.options.noServer) {
          throw new Error('The server is operating in "noServer" mode');
        }
        if (!this._server) return null;
        return this._server.address();
      }
      /**
       * Stop the server from accepting new connections and emit the `'close'` event
       * when all existing connections are closed.
       *
       * @param {Function} [cb] A one-time listener for the `'close'` event
       * @public
       */
      close(cb) {
        if (this._state === CLOSED) {
          if (cb) {
            this.once("close", () => {
              cb(new Error("The server is not running"));
            });
          }
          process.nextTick(emitClose, this);
          return;
        }
        if (cb) this.once("close", cb);
        if (this._state === CLOSING) return;
        this._state = CLOSING;
        if (this.options.noServer || this.options.server) {
          if (this._server) {
            this._removeListeners();
            this._removeListeners = this._server = null;
          }
          if (this.clients) {
            if (!this.clients.size) {
              process.nextTick(emitClose, this);
            } else {
              this._shouldEmitClose = true;
            }
          } else {
            process.nextTick(emitClose, this);
          }
        } else {
          const server = this._server;
          this._removeListeners();
          this._removeListeners = this._server = null;
          server.close(() => {
            emitClose(this);
          });
        }
      }
      /**
       * See if a given request should be handled by this server instance.
       *
       * @param {http.IncomingMessage} req Request object to inspect
       * @return {Boolean} `true` if the request is valid, else `false`
       * @public
       */
      shouldHandle(req) {
        if (this.options.path) {
          const index = req.url.indexOf("?");
          const pathname = index !== -1 ? req.url.slice(0, index) : req.url;
          if (pathname !== this.options.path) return false;
        }
        return true;
      }
      /**
       * Handle a HTTP Upgrade request.
       *
       * @param {http.IncomingMessage} req The request object
       * @param {Duplex} socket The network socket between the server and client
       * @param {Buffer} head The first packet of the upgraded stream
       * @param {Function} cb Callback
       * @public
       */
      handleUpgrade(req, socket, head, cb) {
        socket.on("error", socketOnError);
        const key3 = req.headers["sec-websocket-key"];
        const upgrade = req.headers.upgrade;
        const version = req.headers["sec-websocket-version"];
        if (req.method !== "GET") {
          const message = "Invalid HTTP method";
          abortHandshakeOrEmitwsClientError(this, req, socket, 405, message);
          return;
        }
        if (upgrade === void 0 || upgrade.toLowerCase() !== "websocket") {
          const message = "Invalid Upgrade header";
          abortHandshakeOrEmitwsClientError(this, req, socket, 400, message);
          return;
        }
        if (key3 === void 0 || !keyRegex.test(key3)) {
          const message = "Missing or invalid Sec-WebSocket-Key header";
          abortHandshakeOrEmitwsClientError(this, req, socket, 400, message);
          return;
        }
        if (version !== "13" && version !== "8") {
          const message = "Missing or invalid Sec-WebSocket-Version header";
          abortHandshakeOrEmitwsClientError(this, req, socket, 400, message, {
            "Sec-WebSocket-Version": "13, 8"
          });
          return;
        }
        if (!this.shouldHandle(req)) {
          abortHandshake(socket, 400);
          return;
        }
        const secWebSocketProtocol = req.headers["sec-websocket-protocol"];
        let protocols = /* @__PURE__ */ new Set();
        if (secWebSocketProtocol !== void 0) {
          try {
            protocols = subprotocol2.parse(secWebSocketProtocol);
          } catch (err) {
            const message = "Invalid Sec-WebSocket-Protocol header";
            abortHandshakeOrEmitwsClientError(this, req, socket, 400, message);
            return;
          }
        }
        const secWebSocketExtensions = req.headers["sec-websocket-extensions"];
        const extensions = {};
        if (this.options.perMessageDeflate && secWebSocketExtensions !== void 0) {
          const perMessageDeflate = new PerMessageDeflate2({
            ...this.options.perMessageDeflate,
            isServer: true,
            maxPayload: this.options.maxPayload
          });
          try {
            const offers = extension2.parse(secWebSocketExtensions);
            if (offers[PerMessageDeflate2.extensionName]) {
              perMessageDeflate.accept(offers[PerMessageDeflate2.extensionName]);
              extensions[PerMessageDeflate2.extensionName] = perMessageDeflate;
            }
          } catch (err) {
            const message = "Invalid or unacceptable Sec-WebSocket-Extensions header";
            abortHandshakeOrEmitwsClientError(this, req, socket, 400, message);
            return;
          }
        }
        if (this.options.verifyClient) {
          const info = {
            origin: req.headers[`${version === "8" ? "sec-websocket-origin" : "origin"}`],
            secure: !!(req.socket.authorized || req.socket.encrypted),
            req
          };
          if (this.options.verifyClient.length === 2) {
            this.options.verifyClient(info, (verified, code, message, headers) => {
              if (!verified) {
                return abortHandshake(socket, code || 401, message, headers);
              }
              this.completeUpgrade(
                extensions,
                key3,
                protocols,
                req,
                socket,
                head,
                cb
              );
            });
            return;
          }
          if (!this.options.verifyClient(info)) return abortHandshake(socket, 401);
        }
        this.completeUpgrade(extensions, key3, protocols, req, socket, head, cb);
      }
      /**
       * Upgrade the connection to WebSocket.
       *
       * @param {Object} extensions The accepted extensions
       * @param {String} key The value of the `Sec-WebSocket-Key` header
       * @param {Set} protocols The subprotocols
       * @param {http.IncomingMessage} req The request object
       * @param {Duplex} socket The network socket between the server and client
       * @param {Buffer} head The first packet of the upgraded stream
       * @param {Function} cb Callback
       * @throws {Error} If called more than once with the same socket
       * @private
       */
      completeUpgrade(extensions, key3, protocols, req, socket, head, cb) {
        if (!socket.readable || !socket.writable) return socket.destroy();
        if (socket[kWebSocket]) {
          throw new Error(
            "server.handleUpgrade() was called more than once with the same socket, possibly due to a misconfiguration"
          );
        }
        if (this._state > RUNNING) return abortHandshake(socket, 503);
        const digest = createHash3("sha1").update(key3 + GUID).digest("base64");
        const headers = [
          "HTTP/1.1 101 Switching Protocols",
          "Upgrade: websocket",
          "Connection: Upgrade",
          `Sec-WebSocket-Accept: ${digest}`
        ];
        const ws = new this.options.WebSocket(null, void 0, this.options);
        if (protocols.size) {
          const protocol = this.options.handleProtocols ? this.options.handleProtocols(protocols, req) : protocols.values().next().value;
          if (protocol) {
            headers.push(`Sec-WebSocket-Protocol: ${protocol}`);
            ws._protocol = protocol;
          }
        }
        if (extensions[PerMessageDeflate2.extensionName]) {
          const params = extensions[PerMessageDeflate2.extensionName].params;
          const value = extension2.format({
            [PerMessageDeflate2.extensionName]: [params]
          });
          headers.push(`Sec-WebSocket-Extensions: ${value}`);
          ws._extensions = extensions;
        }
        this.emit("headers", headers, req);
        socket.write(headers.concat("\r\n").join("\r\n"));
        socket.removeListener("error", socketOnError);
        ws.setSocket(socket, head, {
          allowSynchronousEvents: this.options.allowSynchronousEvents,
          maxBufferedChunks: this.options.maxBufferedChunks,
          maxFragments: this.options.maxFragments,
          maxPayload: this.options.maxPayload,
          skipUTF8Validation: this.options.skipUTF8Validation
        });
        if (this.clients) {
          this.clients.add(ws);
          ws.on("close", () => {
            this.clients.delete(ws);
            if (this._shouldEmitClose && !this.clients.size) {
              process.nextTick(emitClose, this);
            }
          });
        }
        cb(ws, req);
      }
    };
    module.exports = WebSocketServer2;
    function addListeners(server, map) {
      for (const event of Object.keys(map)) server.on(event, map[event]);
      return function removeListeners() {
        for (const event of Object.keys(map)) {
          server.removeListener(event, map[event]);
        }
      };
    }
    function emitClose(server) {
      server._state = CLOSED;
      server.emit("close");
    }
    function socketOnError() {
      this.destroy();
    }
    function abortHandshake(socket, code, message, headers) {
      message = message || http.STATUS_CODES[code];
      headers = {
        Connection: "close",
        "Content-Type": "text/html",
        "Content-Length": Buffer.byteLength(message),
        ...headers
      };
      socket.once("finish", socket.destroy);
      socket.end(
        `HTTP/1.1 ${code} ${http.STATUS_CODES[code]}\r
` + Object.keys(headers).map((h) => `${h}: ${headers[h]}`).join("\r\n") + "\r\n\r\n" + message
      );
    }
    function abortHandshakeOrEmitwsClientError(server, req, socket, code, message, headers) {
      if (server.listenerCount("wsClientError")) {
        const err = new Error(message);
        Error.captureStackTrace(err, abortHandshakeOrEmitwsClientError);
        server.emit("wsClientError", err, socket, req);
      } else {
        abortHandshake(socket, code, message, headers);
      }
    }
  }
});

// src/cli.ts
import { existsSync as existsSync12, mkdirSync as mkdirSync13, readFileSync as readFileSync10 } from "node:fs";
import { basename as basename11 } from "node:path";
import { createInterface } from "node:readline";
import { Writable } from "node:stream";

// src/alone.ts
import { createRequire } from "node:module";
var { DatabaseSync: Database } = createRequire(import.meta.url)("node:sqlite");
var BUSY = 5;
var RunsAlready = class extends Error {
};
var Alone = class {
  file;
  lock = null;
  constructor(file) {
    this.file = file;
  }
  async take(answers, patienceMs = 1e4) {
    for (const until = Date.now() + patienceMs; ; await new Promise((again) => setTimeout(again, 200))) {
      if (await answers())
        throw new RunsAlready("aquarius-sync is running already.");
      if (this.isFree())
        return;
      if (Date.now() > until)
        throw new Error("Another aquarius-sync is running, and it doesn't answer.");
    }
  }
  isFree() {
    const lock = new Database(this.file);
    try {
      lock.exec("pragma journal_mode = memory; begin exclusive");
    } catch (e) {
      lock.close();
      if (e.errcode === BUSY)
        return false;
      throw e;
    }
    this.lock = lock;
    return true;
  }
  letGo() {
    this.lock?.close();
    this.lock = null;
  }
};

// src/control.ts
import { randomBytes as randomBytes3 } from "node:crypto";
import { createReadStream, existsSync as existsSync11, mkdirSync as mkdirSync12, mkdtempSync, readFileSync as readFileSync9, renameSync as renameSync10, rmSync as rmSync8, statSync as statSync7, writeFileSync as writeFileSync8 } from "node:fs";
import { Readable as Readable2 } from "node:stream";

// src/outside.ts
import { createWriteStream, lstatSync, mkdirSync, openSync, readdirSync, readFileSync, renameSync, rmSync, statfsSync, statSync } from "node:fs";
import { homedir as homedir2, platform, userInfo } from "node:os";
import { basename, isAbsolute, join as join2, resolve, sep } from "node:path";
import { Readable } from "node:stream";
import { pipeline } from "node:stream/promises";

// src/names.ts
var LONGEST = 255;
function fit(stem, end) {
  let bytes = Buffer.byteLength(stem + end);
  if (bytes <= LONGEST)
    return stem + end;
  const chars = [...stem];
  while (bytes > LONGEST && chars.length)
    bytes -= Buffer.byteLength(chars.pop());
  return chars.length ? chars.join("") + end : fit(stem + end, "");
}
function betweenNames(id, listed) {
  const [stem, ext] = split(listed);
  return fit(`.aqsync-${id}.name.${stem}`, ext).replace(/[. ]+$/, "");
}
function sanitize(name) {
  let s = name.replaceAll("/", "_").replaceAll("\0", "");
  if (s === "." || s === ".." || s === "")
    s = "_";
  return fit(...split(s));
}
function split(name) {
  const dot = name.search(/(?<=.)\.[^.\s]*$/s);
  if (dot < 0)
    return [name, ""];
  return [name.slice(0, dot), name.slice(dot)];
}
function pad(n) {
  return String(n).padStart(2, "0");
}
function stamp(date) {
  return `${date.getFullYear()}-${pad(date.getMonth() + 1)}-${pad(date.getDate())} ${pad(date.getHours())}-${pad(date.getMinutes())}`;
}
var NOT_EVERYWHERE = /[<>:"|?*\\\u0000-\u001f]/;
function annotated(name, note) {
  const [stem, ext] = split(name);
  return fit(stem, ` (${note.replace(new RegExp(NOT_EVERYWHERE, "g"), "-")})${ext}`);
}
function conflictCopyName(name, deviceName2, at) {
  return annotated(name, `conflict from ${deviceName2}, ${stamp(at)}`);
}
function preservedName(name, at) {
  return annotated(name, `deleted on server, ${stamp(at)}`);
}
function uniqueName(candidate, taken) {
  if (!taken.has(candidate))
    return candidate;
  const [stem, ext] = split(candidate);
  for (let n = 2; ; n++) {
    const attempt = fit(stem, ` ${n}${ext}`);
    if (!taken.has(attempt))
      return attempt;
  }
}
function fold(name) {
  return name.normalize("NFC").replace(/\.+$/, "").toUpperCase();
}
function writesSo(name, listed) {
  const [asked, is] = [name.normalize("NFC"), listed.normalize("NFC")];
  return is === asked || is === asked.replace(/\.+$/, "");
}

// src/paths.ts
import { existsSync } from "node:fs";
import { homedir } from "node:os";
import { join } from "node:path";
var DRIVE = process.env.AQUARIUS_SYNC_NAME || "Aquarius Drive";
var WINDOW = process.env.AQUARIUS_SYNC_NAME ? "Files" : "the Aquarius Drive window";
var FORMER_NAME = "Aquarius";
function resolvePaths(env = process.env) {
  const home = env.HOME || homedir();
  const state = env.AQUARIUS_SYNC_STATE ?? join(env.XDG_STATE_HOME ?? join(home, ".local", "state"), "aquarius-sync");
  const data = env.XDG_DATA_HOME ?? join(home, ".local", "share");
  const isFormer = !env.AQUARIUS_SYNC_NAME || existsSync(join(home, FORMER_NAME, ".drivesync"));
  return {
    ...env.AQUARIUS_SYNC_ROOT ? { root: env.AQUARIUS_SYNC_ROOT } : { root: join(home, isFormer ? FORMER_NAME : env.AQUARIUS_SYNC_NAME), home },
    state,
    runtime: env.AQUARIUS_SYNC_RUNTIME ?? (env.XDG_RUNTIME_DIR ? join(env.XDG_RUNTIME_DIR, "aquarius-sync") : join(state, "run")),
    trash: env.AQUARIUS_SYNC_TRASH ?? join(data, "Trash"),
    deleted: env.AQUARIUS_SYNC_DELETED ?? join(data, "aquarius-sync", "deleted"),
    apart: !!env.AQUARIUS_SYNC_APART
  };
}
var storeFile = (p) => join(p.state, "sync.sqlite");
var settingsFile = (p) => join(p.state, "settings.json");
var lockFile = (p) => join(p.state, "service.lock");
var sessionFile = (p) => join(p.state, "session.json");
var askFile = (p) => join(p.state, "ask.json");
var toldFile = (p) => join(p.state, "told.json");
var tempDir = (p) => join(p.state, "tmp");
var statusFile = (p) => join(p.runtime, "status.json");

// src/outside.ts
function mountRoots() {
  const user = userInfo().username;
  return platform() === "darwin" ? ["/Volumes"] : [`/run/media/${user}`, `/media/${user}`, "/media", "/mnt"];
}
function space(path) {
  try {
    const s = statfsSync(path);
    return { totalBytes: Number(s.blocks) * Number(s.bsize), freeBytes: Number(s.bavail) * Number(s.bsize) };
  } catch {
    return { totalBytes: null, freeBytes: null };
  }
}
function externalDrives(env = process.env) {
  let paths2;
  if (env.AQUARIUS_SYNC_DRIVES !== void 0) {
    paths2 = env.AQUARIUS_SYNC_DRIVES.split(":").filter(Boolean);
  } else if (platform() === "linux") {
    const roots = mountRoots();
    let mounts2 = "";
    try {
      mounts2 = readFileSync("/proc/mounts", "utf8");
    } catch {
      mounts2 = "";
    }
    paths2 = mounts2.split("\n").map((line) => line.split(" ")[1]).filter(Boolean).map((p) => p.replace(/\\([0-7]{3})/g, (_, oct) => String.fromCharCode(parseInt(oct, 8)))).filter((p) => roots.some((r) => p.startsWith(r + "/") && p !== r));
  } else {
    paths2 = [];
    for (const root of mountRoots()) {
      try {
        for (const name of readdirSync(root)) {
          const p = join2(root, name);
          try {
            if (resolve(p) !== "/" && statSync(p).isDirectory() && statSync(p).dev !== statSync("/").dev)
              paths2.push(p);
          } catch {
          }
        }
      } catch {
      }
    }
  }
  const seen = /* @__PURE__ */ new Set();
  const drives = [];
  for (const raw of paths2) {
    const path = resolve(raw);
    if (seen.has(path))
      continue;
    seen.add(path);
    try {
      if (!statSync(path).isDirectory())
        continue;
    } catch {
      continue;
    }
    drives.push({ path, name: basename(path) || path, ...space(path) });
  }
  return drives.sort((a, b) => a.name.localeCompare(b.name));
}
function insideDrive(path, drives) {
  if (!isAbsolute(path))
    throw new Error("That isn't on a drive.");
  const want = resolve(path);
  if (!drives.some((d) => want === d.path || want.startsWith(d.path + sep)))
    throw new Error("That isn't on a connected drive.");
  return want;
}
function listFolder(path) {
  const entries = [];
  for (const name of readdirSync(path)) {
    if (name.startsWith("."))
      continue;
    try {
      const st = statSync(join2(path, name));
      if (!st.isDirectory() && !st.isFile())
        continue;
      entries.push({ name, isDirectory: st.isDirectory(), size: st.isDirectory() ? 0 : st.size, modifiedMs: st.mtimeMs });
    } catch {
    }
  }
  return entries.sort((a, b) => a.isDirectory === b.isDirectory ? a.name.localeCompare(b.name, void 0, { numeric: true }) : a.isDirectory ? -1 : 1);
}
var LinkUnreachable = class extends Error {
};
var LinkClient = class _LinkClient {
  drive;
  endpoint = null;
  constructor(drive) {
    this.drive = drive;
  }
  async reach() {
    if (this.endpoint)
      return this.endpoint;
    let refused = false;
    for (const raw of this.drive.endpoints) {
      const base = raw.replace(/\/+$/, "");
      try {
        const res = await fetch(`${base}/v1/ping`, { headers: this.auth(), signal: AbortSignal.timeout(3e3) });
        if (res.ok)
          return this.endpoint = base;
        if (res.status === 401)
          refused = true;
      } catch {
      }
    }
    throw new LinkUnreachable(refused ? `${this.drive.deviceName} refused this computer. Open ${DRIVE} there and try again.` : `Can't reach ${this.drive.deviceName}. It may be asleep, ${DRIVE} may be closed there, or this computer is on another network.`);
  }
  auth() {
    return { authorization: `Bearer ${this.drive.token}` };
  }
  async url(route, path, extra = {}) {
    const q = new URLSearchParams({ drive: this.drive.key, path, ...extra });
    return `${await this.reach()}/v1/${route}?${q.toString().replace(/\+/g, "%20")}`;
  }
  static check(res) {
    if (res.ok)
      return;
    if (res.status === 401)
      throw new Error(`The Mac refused this computer. Open ${DRIVE} there and try again.`);
    if (res.status === 503)
      throw new Error("That drive isn't plugged into the Mac right now.");
    if (res.status === 404)
      throw new Error("That isn't on the drive any more.");
    throw new Error(`The Mac answered ${res.status}.`);
  }
  async list(path) {
    let res;
    try {
      res = await fetch(await this.url("list", path), { headers: this.auth(), signal: AbortSignal.timeout(2e4) });
    } catch (e) {
      if (e instanceof LinkUnreachable)
        throw e;
      this.endpoint = null;
      throw new LinkUnreachable(`Can't reach ${this.drive.deviceName}.`);
    }
    _LinkClient.check(res);
    const body = await res.json();
    return body.entries.map((e) => ({ name: e.name, isDirectory: e.isDirectory, size: e.size, modifiedMs: e.modified == null ? null : e.modified * 1e3 })).sort((a, b) => a.isDirectory === b.isDirectory ? a.name.localeCompare(b.name, void 0, { numeric: true }) : a.isDirectory ? -1 : 1);
  }
  async file(path, range) {
    const headers = { ...this.auth() };
    if (range)
      headers.range = range;
    try {
      return await fetch(await this.url("file", path), { headers });
    } catch (e) {
      if (e instanceof LinkUnreachable)
        throw e;
      this.endpoint = null;
      throw new LinkUnreachable(`Can't reach ${this.drive.deviceName}.`);
    }
  }
  async download(path, destDir) {
    const names = path.split("/").filter(Boolean);
    const entry = (await this.list(names.slice(0, -1).join("/"))).find((e) => e.name === names.at(-1));
    if (!entry)
      throw new Error("That isn't on the drive any more.");
    const fetchInto = async (dir, remote, { name, isDirectory }) => {
      if (isDirectory) {
        const local = freeIn(dir, name);
        mkdirSync(local);
        try {
          for (const child of await this.list(remote))
            await fetchInto(local, `${remote}/${child.name}`, child);
        } catch (e) {
          rmSync(local, { recursive: true, force: true });
          throw e;
        }
        return local;
      }
      const res = await this.file(remote);
      _LinkClient.check(res);
      if (!res.body)
        throw new Error("The Mac sent nothing.");
      const part = freeIn(dir, `${name}.part`);
      const fd = openSync(part, "wx");
      try {
        await pipeline(Readable.fromWeb(res.body), createWriteStream(part, { fd }));
        const local = freeIn(dir, name);
        renameSync(part, local);
        return local;
      } catch (e) {
        rmSync(part, { force: true });
        throw e;
      }
    };
    mkdirSync(destDir, { recursive: true });
    return fetchInto(destDir, names.join("/"), entry);
  }
};
function freeIn(dir, name) {
  return join2(dir, uniqueName(sanitize(name), { has: (n) => lstatSync(join2(dir, n), { throwIfNoEntry: false }) !== void 0 }));
}
function downloadsFolder() {
  return join2(homedir2(), "Downloads");
}

// src/control.ts
import { createServer } from "node:http";
import { hostname as hostname2 } from "node:os";
import { basename as basename10, extname as extname2, join as join13 } from "node:path";

// src/api.ts
import { open } from "node:fs/promises";

// node_modules/ws/wrapper.mjs
var import_stream = __toESM(require_stream(), 1);
var import_extension = __toESM(require_extension(), 1);
var import_permessage_deflate = __toESM(require_permessage_deflate(), 1);
var import_receiver = __toESM(require_receiver(), 1);
var import_sender = __toESM(require_sender(), 1);
var import_subprotocol = __toESM(require_subprotocol(), 1);
var import_websocket = __toESM(require_websocket(), 1);
var import_websocket_server = __toESM(require_websocket_server(), 1);
var wrapper_default = import_websocket.default;

// src/api.ts
var ApiError = class extends Error {
  status;
  words;
  code;
  details;
  constructor(status2, words, code, details) {
    super(`${status2} ${words}${code ? ` (${code})` : ""}`);
    this.status = status2;
    this.words = words;
    this.code = code;
    this.details = details;
  }
  get isStaleBase() {
    return this.code === "stale_base";
  }
  get isLeased() {
    return this.code === "leased";
  }
  get isGone() {
    return this.status === 404 || this.status === 403;
  }
  get currentVersion() {
    return this.details?.current ?? null;
  }
  get conflictVersionId() {
    const v = this.details?.conflictVersionId;
    return typeof v === "string" ? v : void 0;
  }
  get holder() {
    return this.details?.holder;
  }
};
var isApiError = (e) => e instanceof ApiError;
function isUnreachable(e) {
  if (isApiError(e))
    return e.status >= 500 || e.status === 401;
  return e instanceof Error && (e.name === "TypeError" || e.name === "AbortError" || e.name === "TimeoutError" || /fetch failed|ECONNREFUSED|ENOTFOUND|EHOSTUNREACH|ETIMEDOUT|ECONNRESET/.test(`${e.message} ${String(e.cause ?? "")}`));
}
var FileChanged = class extends Error {
  path;
  constructor(path) {
    super("the file changed while it was being sent");
    this.path = path;
  }
};
var TIMEOUT_MS = 6e4;
var NOBODY = "00000000-0000-0000-0000-000000000000";
var CHUNK_TRIES = 3;
var pause = (attempt) => new Promise((r) => setTimeout(r, attempt * 400));
var DriveApi = class {
  baseUrl;
  token;
  constructor(baseUrl, token) {
    this.baseUrl = baseUrl;
    this.token = token;
    this.baseUrl = baseUrl.replace(/\/+$/, "");
  }
  setToken(token) {
    this.token = token;
  }
  async req(method, path, body, timeoutMs = TIMEOUT_MS) {
    const headers = {};
    if (this.token)
      headers.authorization = `Bearer ${this.token}`;
    if (body !== void 0)
      headers["content-type"] = "application/json";
    const res = await fetch(this.baseUrl + path, {
      method,
      headers,
      body: body === void 0 ? void 0 : JSON.stringify(body),
      signal: AbortSignal.timeout(timeoutMs)
    });
    const text = await res.text();
    let json = void 0;
    if (text) {
      try {
        json = JSON.parse(text);
      } catch {
        json = { error: text };
      }
    }
    if (!res.ok)
      throw new ApiError(res.status, json?.error ?? res.statusText, json?.code, json?.details);
    return json;
  }
  login(email, password, device2) {
    return this.req("POST", "/auth/login", { email, password, device: device2 });
  }
  health() {
    return this.req("GET", "/health", void 0, 3e3);
  }
  ask(question2) {
    return this.req("POST", "/asks", question2, 1e4);
  }
  askState(id) {
    return this.req("GET", `/asks/${id}`, void 0, 1e4);
  }
  async withdrawAsk(id) {
    await this.req("DELETE", `/asks/${id}`, void 0, 5e3);
  }
  asks() {
    return this.req("GET", "/asks");
  }
  answerAsk(id, yes) {
    return this.req("POST", `/asks/${id}/answer`, { yes });
  }
  devices() {
    return this.req("GET", "/devices");
  }
  async removeDevice(id) {
    await this.req("DELETE", `/devices/${id}`, void 0, 5e3);
  }
  listNodes(parentId) {
    return this.req("GET", `/nodes?parentId=${parentId ?? ""}`);
  }
  getNode(id) {
    return this.req("GET", `/nodes/${id}`);
  }
  createFolder(parentId, name) {
    return this.req("POST", "/folders", { parentId, name });
  }
  patchNode(id, patch) {
    return this.req("PATCH", `/nodes/${id}`, patch);
  }
  deleteNode(id) {
    return this.req("DELETE", `/nodes/${id}`);
  }
  isAdmin() {
    return this.isGiven(`/devices?userId=${NOBODY}`);
  }
  hasVersion(nodeId, versionId) {
    return this.isGiven(`${versionPath(nodeId, versionId)}?at=0`);
  }
  async isGiven(path) {
    try {
      await this.req("GET", path);
      return true;
    } catch (e) {
      if (isApiError(e) && e.isGone)
        return false;
      throw e;
    }
  }
  links() {
    return this.req("GET", "/links");
  }
  async cursor() {
    return (await this.req("GET", "/changes/cursor")).cursor;
  }
  changes(since, limit = 200) {
    return this.req("GET", `/changes?since=${encodeURIComponent(since)}&limit=${limit}`);
  }
  openStream(onFrame) {
    const url = this.baseUrl.replace(/^http/, "ws") + "/changes/stream";
    const ws = new wrapper_default(url, { headers: this.token ? { authorization: `Bearer ${this.token}` } : {} });
    let failure;
    const closed = new Promise((resolve5) => {
      ws.on("close", () => resolve5(failure));
    });
    ws.on("unexpected-response", (_req, res) => {
      failure = new ApiError(res.statusCode ?? 0, "the server refused the connection");
      ws.terminate();
    });
    ws.on("error", (e) => {
      failure ??= e;
    });
    ws.on("message", (data) => {
      try {
        onFrame(JSON.parse(String(data)));
      } catch {
      }
    });
    return { close: () => ws.close(), closed };
  }
  detach(versionId, name) {
    return this.req("POST", `/versions/${versionId}/detach`, name === void 0 ? {} : { name });
  }
  listVersions(nodeId) {
    return this.req("GET", `/nodes/${nodeId}/versions`);
  }
  beginUpload(parentId, name, sizeBytes, base, changedMs) {
    const modifiedAt = changedMs >= 0 && changedMs < Date.UTC(9999, 11) ? new Date(changedMs).toISOString() : void 0;
    return this.req("POST", "/uploads/begin", { parentId, name, sizeBytes, baseVersionId: base, modifiedAt });
  }
  uploadState(representationId) {
    return this.req("GET", `/uploads/reps/${representationId}`);
  }
  finalizeUpload(representationId) {
    return this.req("POST", `/uploads/reps/${representationId}/finalize`);
  }
  async sendChunks(localPath, upload, still, onProgress, signal) {
    const plan = [...upload.chunks].sort((a, b) => a.idx - b.idx);
    let latest = plan;
    const total = plan.reduce((n, c) => n + c.sizeBytes, 0);
    let sent = plan.reduce((n, c) => n + (c.uploaded ? c.sizeBytes : 0), 0);
    onProgress?.(sent, total);
    const fh = await open(localPath, "r");
    try {
      let offset = 0;
      for (const { idx, sizeBytes, uploaded } of plan) {
        const start = offset;
        offset += sizeBytes;
        if (uploaded)
          continue;
        const buf = Buffer.alloc(sizeBytes);
        const { bytesRead } = await fh.read(buf, 0, sizeBytes, start);
        if (bytesRead !== sizeBytes || !still(await fh.stat()))
          throw new FileChanged(localPath);
        for (let attempt = 1; ; attempt++) {
          signal?.throwIfAborted();
          const chunk = latest.find((c) => c.idx === idx);
          if (chunk.uploaded)
            break;
          try {
            const res = await fetch(chunk.uploadUrl, { method: "PUT", body: buf, signal: within(TIMEOUT_MS * 5, signal) });
            if (!res.ok)
              throw new ApiError(502, `storage refused chunk ${idx}: ${res.status}`);
            await this.req("POST", `/uploads/reps/${upload.representationId}/chunks/${idx}/complete`);
            break;
          } catch (e) {
            if (attempt === CHUNK_TRIES || signal?.aborted || isApiError(e) && e.status < 500)
              throw e;
            await pause(attempt);
            latest = (await this.uploadState(upload.representationId)).chunks;
          }
        }
        sent += sizeBytes;
        onProgress?.(sent, total);
      }
    } finally {
      await fh.close();
    }
  }
  version(nodeId, versionId, prefer = "original", at) {
    return this.req("GET", `${versionPath(nodeId, versionId)}?prefer=${prefer}${at === void 0 ? "" : `&at=${at}`}`);
  }
  async downloadTo(nodeId, dest, onProgress, signal) {
    const ask = () => this.req("GET", `/nodes/${nodeId}/download?prefer=original`);
    let manifest = await ask();
    const sizes = [...manifest.chunks].sort((a, b) => a.idx - b.idx).map((c) => [c.idx, c.sizeBytes]);
    const fh = await open(dest, "w");
    try {
      let offset = 0;
      for (const [idx, sizeBytes] of sizes) {
        for (let attempt = 1; ; attempt++) {
          signal?.throwIfAborted();
          try {
            const url = manifest.chunks.find((c) => c.idx === idx).downloadUrl;
            await fh.write(await this.chunk(url, idx, sizeBytes, signal), 0, sizeBytes, offset);
            break;
          } catch (e) {
            if (attempt === CHUNK_TRIES || signal?.aborted || e.code === "ENOSPC")
              throw e;
            await pause(attempt);
            const again = await ask();
            if (again.versionId !== manifest.versionId)
              throw new Error("it changed on the server while it was coming");
            manifest = again;
          }
        }
        offset += sizeBytes;
        onProgress?.(offset);
      }
      if (manifest.modifiedAt)
        await fh.utimes(/* @__PURE__ */ new Date(), new Date(manifest.modifiedAt)).catch(() => {
        });
      await fh.sync();
    } finally {
      await fh.close();
    }
    return manifest;
  }
  async holds(nodeId, versionId, signal) {
    const { kind, chunks } = await this.version(nodeId, versionId);
    const pieces = chunks.filter((c) => c.sizeBytes > 0);
    let isWhole = kind === "original";
    const ask = async () => {
      for (let c = pieces.pop(); c && isWhole; c = pieces.pop()) {
        if (await this.sizeInStorage(c.downloadUrl, signal) !== c.sizeBytes)
          isWhole = false;
      }
    };
    await Promise.all(Array.from({ length: 8 }, ask));
    return isWhole;
  }
  async sizeInStorage(url, signal) {
    for (let attempt = 1; ; attempt++) {
      signal?.throwIfAborted();
      try {
        const res = await fetch(url, { headers: { range: "bytes=0-0" }, signal: within(TIMEOUT_MS * 5, signal) });
        let bytes = 0;
        for await (const part of res.body ?? [])
          bytes += part.length;
        if (res.status === 404)
          return null;
        if (!res.ok)
          throw new ApiError(502, `storage didn't answer: ${res.status}`);
        return res.status === 206 ? Number(res.headers.get("content-range")?.split("/")[1]) : bytes;
      } catch (e) {
        if (attempt === CHUNK_TRIES || signal?.aborted)
          throw e;
        await pause(attempt);
      }
    }
  }
  async chunk(url, idx, sizeBytes, signal) {
    const res = await fetch(url, { signal: within(TIMEOUT_MS * 5, signal) });
    if (!res.ok)
      throw new Error(`storage refused chunk ${idx}: ${res.status}`);
    const buf = Buffer.from(await res.arrayBuffer());
    if (buf.length !== sizeBytes)
      throw new Error(`chunk ${idx} is ${buf.length} bytes, expected ${sizeBytes}`);
    return buf;
  }
};
var versionPath = (nodeId, versionId) => `/nodes/${nodeId}/versions/${versionId}/download`;
function within(ms, signal) {
  const timeout = AbortSignal.timeout(ms);
  return signal ? AbortSignal.any([signal, timeout]) : timeout;
}

// src/asking.ts
import { existsSync as existsSync5, readFileSync as readFileSync4, unlinkSync as unlinkSync2 } from "node:fs";

// src/nearby.ts
import { createSocket } from "node:dgram";
import { networkInterfaces } from "node:os";

// ../shared/mdns.ts
var GROUP = "224.0.0.251";
var PORT = 5353;
var SERVICE = "_aquarius-drive._tcp.local";
var [PTR, TXT, SRV, ANY] = [12, 16, 33, 255];
var IN = 1;
function question() {
  return Buffer.concat([header(0, 1, 0, 0), nameBytes(SERVICE), u16(PTR, IN)]);
}
function found(packet) {
  return read(packet, ({ isAnswer, records }) => records.filter((r) => isAnswer && r.type === SRV && r.name.endsWith(`.${SERVICE}`) && r.data.length > 6).map((r) => ({ name: r.first, port: r.data.readUInt16BE(4) }))) ?? [];
}
function read(packet, use) {
  try {
    let at = 12;
    const nameHere = () => {
      const labels = labelsAt(packet, at);
      at = labels.end;
      return labels.all;
    };
    const [isAnswer, asked, ...told] = [(packet[2] & 128) !== 0, ...[4, 6, 8, 10].map((o) => packet.readUInt16BE(o))];
    const questions = Array.from({ length: asked }, () => {
      const name = nameHere().join(".").toLowerCase();
      at += 4;
      return { name, type: packet.readUInt16BE(at - 4) };
    });
    const records = Array.from({ length: told.reduce((n, m) => n + m, 0) }, () => {
      const labels = nameHere();
      const [type, length] = [packet.readUInt16BE(at), packet.readUInt16BE(at + 8)];
      at += 10 + length;
      if (at > packet.length)
        throw new RangeError("cut off");
      return { name: labels.join(".").toLowerCase(), first: labels[0] ?? "", type, data: packet.subarray(at - length, at) };
    });
    return use({ isAnswer, questions, records });
  } catch {
    return null;
  }
}
function labelsAt(packet, at) {
  const all = [];
  let end = 0;
  for (let from = at, length = packet.readUInt8(at); length; length = packet.readUInt8(at)) {
    if (length < 64) {
      if (all.push(packet.toString("utf8", at + 1, at + 1 + length)) > 127)
        throw new RangeError("too long");
      at += 1 + length;
      continue;
    }
    const to = packet.readUInt16BE(at) & 16383;
    if (to >= from)
      throw new RangeError("points forward");
    end ||= at + 2;
    from = at = to;
  }
  return { all, end: end || at + 1 };
}
var header = (flags, questions, answers, more) => u16(0, flags, questions, answers, 0, more);
var u16 = (...numbers) => Buffer.from(Uint8Array.from(numbers.flatMap((n) => [n >> 8, n & 255])));
var labelBytes = (text) => Buffer.concat([Buffer.from([Buffer.byteLength(text)]), Buffer.from(text)]);
var nameBytes = (name) => Buffer.concat([...name.split(".").map(labelBytes), Buffer.from([0])]);

// src/nearby.ts
var DRIVE_PORT = 8787;
var ownAddresses = () => Object.values(networkInterfaces()).flatMap((all) => (all ?? []).filter((a) => a.family === "IPv4" && !a.internal).map((a) => a.address));
async function findDrives(forMs = 1500) {
  const own = ownAddresses();
  const seen = /* @__PURE__ */ new Set();
  const drives = /* @__PURE__ */ new Map();
  const checks = [];
  const socket = createSocket({ type: "udp4", reuseAddr: true });
  try {
    await new Promise((resolve5, reject) => {
      socket.once("error", reject);
      socket.bind(PORT, resolve5);
    });
    socket.on("error", () => {
    });
    socket.setMulticastTTL(255);
    socket.on("message", (packet, from) => {
      for (const { port } of found(packet)) {
        const server = `http://${own.includes(from.address) ? "127.0.0.1" : from.address}:${port}`;
        if (seen.has(server))
          continue;
        seen.add(server);
        checks.push(driveAt(server).then((d) => void (d && !drives.has(d.name) && drives.set(d.name, d))));
      }
    });
    const isIn = own.filter((address) => {
      try {
        socket.addMembership(GROUP, address);
        return true;
      } catch {
        return false;
      }
    });
    for (const wait2 of [forMs / 3, forMs * 2 / 3]) {
      for (const address of isIn) {
        socket.setMulticastInterface(address);
        await new Promise((sent) => socket.send(question(), PORT, GROUP, sent));
      }
      await new Promise((r) => setTimeout(r, wait2));
    }
  } catch {
  } finally {
    socket.close();
  }
  await Promise.all(checks);
  return [...drives.values()];
}
async function findDrive(typed) {
  const drives = await Promise.all(serversFor(typed).map(driveAt));
  return drives.find((d) => d) ?? null;
}
function serversFor(typed) {
  const text = typed.trim().replace(/\/+$/, "");
  let url;
  try {
    url = new URL(text.includes("://") ? text : `http://${text}`);
  } catch {
    return [];
  }
  if (!["http:", "https:"].includes(url.protocol) || url.username)
    return [];
  if (url.protocol === "http:" && !url.port && !/:80$/.test(text))
    url.port = String(DRIVE_PORT);
  const names = /^[a-z0-9-]*[a-z][a-z0-9-]*$/i.test(url.hostname) && url.hostname !== "localhost" ? [url.hostname, `${url.hostname}.local`] : [url.hostname];
  return names.map((name) => `${url.protocol}//${name}${url.port && `:${url.port}`}${url.pathname.replace(/\/+$/, "")}`);
}
async function driveAt(server) {
  try {
    const { service, name } = await new DriveApi(server).health();
    return service === "aquariusdrive" ? { name: name || new URL(server).hostname, server } : null;
  } catch {
    return null;
  }
}
async function forOthers(server) {
  const url = new URL(server);
  if (!["localhost", "127.0.0.1", "[::1]"].includes(url.hostname))
    return server;
  const address = await mainAddress();
  if (address)
    url.hostname = address;
  return url.toString().replace(/\/$/, "");
}
async function mainAddress() {
  const socket = createSocket("udp4");
  try {
    await new Promise((resolve5, reject) => {
      socket.once("error", reject);
      socket.connect(9, "192.0.2.1", resolve5);
    });
    return socket.address().address;
  } catch {
    return ownAddresses()[0];
  } finally {
    socket.close();
  }
}

// src/session.ts
import { existsSync as existsSync2, mkdirSync as mkdirSync2, readFileSync as readFileSync2, renameSync as renameSync2, rmSync as rmSync2, unlinkSync, writeFileSync } from "node:fs";
import { dirname } from "node:path";
function loadSession(file) {
  try {
    const s = JSON.parse(readFileSync2(file, "utf8"));
    return s?.server && s.token ? s : null;
  } catch {
    return null;
  }
}
var saveSession = (file, s) => saveFile(file, s);
function saveFile(file, value) {
  mkdirSync2(dirname(file), { recursive: true, mode: 448 });
  const tmp = `${file}.tmp`;
  rmSync2(tmp, { force: true });
  writeFileSync(tmp, JSON.stringify(value, null, 2) + "\n", { mode: 384, flush: true });
  renameSync2(tmp, file);
}
function clearSession(file) {
  if (existsSync2(file))
    unlinkSync(file);
}

// src/signin.ts
import { rmSync as rmSync4 } from "node:fs";
import { hostname } from "node:os";

// src/location.ts
import { randomUUID } from "node:crypto";
import { accessSync, constants, existsSync as existsSync4, lstatSync as lstatSync3, mkdirSync as mkdirSync4, readdirSync as readdirSync2, readFileSync as readFileSync3, readlinkSync, realpathSync, renameSync as renameSync3, rmSync as rmSync3, statfsSync as statfsSync3, statSync as statSync2, writeFileSync as writeFileSync2 } from "node:fs";
import { basename as basename2, dirname as dirname3, isAbsolute as isAbsolute2, join as join3, relative, resolve as resolve2, sep as sep2 } from "node:path";

// src/apart.ts
import { execFileSync } from "node:child_process";
import { existsSync as existsSync3, lstatSync as lstatSync2, mkdirSync as mkdirSync3, rmdirSync, statfsSync as statfsSync2 } from "node:fs";
import { dirname as dirname2 } from "node:path";
var BTRFS = 2435016766;
var TOP = 256;
var isBtrfs = (dir) => Number(statfsSync2(dir).type) >>> 0 === BTRFS;
function isApart(path) {
  try {
    const s = lstatSync2(path);
    return s.isDirectory() && s.ino === TOP && isBtrfs(path);
  } catch {
    return false;
  }
}
function makeApart(path) {
  mkdirSync3(dirname2(path), { recursive: true });
  try {
    if (isBtrfs(dirname2(path)) && !isApart(path)) {
      if (existsSync3(path))
        rmdirSync(path);
      run("btrfs", "subvolume", "create", path);
      run("restorecon", path);
    }
  } catch {
  }
  mkdirSync3(path, { recursive: true });
}
var run = (program, ...args) => execFileSync(program, args, { stdio: "ignore", timeout: 1e4 });

// src/certain.ts
import { closeSync, fsyncSync, openSync as openSync2 } from "node:fs";
import { open as open2 } from "node:fs/promises";
var LOST = /* @__PURE__ */ new Set(["EIO", "ENOSPC", "EDQUOT"]);
async function certain(path) {
  let f;
  try {
    f = await open2(path, "r");
  } catch {
    return;
  }
  try {
    await f.sync();
  } catch (e) {
    if (LOST.has(e.code))
      throw e;
  } finally {
    await f.close();
  }
}
function certainNow(path) {
  let f;
  try {
    f = openSync2(path, "r");
  } catch {
    return;
  }
  try {
    certainOpen(f);
  } finally {
    closeSync(f);
  }
}
function certainOpen(f) {
  try {
    fsyncSync(f);
  } catch (e) {
    if (LOST.has(e.code))
      throw e;
  }
}

// src/location.ts
var DRIVE_FOLDERS = [DRIVE, "Aquarius Drive"];
var MARKER_DIR = ".drivesync";
var markerFile = (root) => join3(root, MARKER_DIR, "library.json");
var LOCATION_KEY = "library_location";
var ID_KEY = "library_id";
var NAME_KEY = "library_name";
var SEPARATE_KEY = "library_separate_disk";
var EDITION_KEY = "library_edition";
var DriveUnavailable = class extends Error {
  constructor(message = `The ${DRIVE} folder isn't there right now.`) {
    super(message);
    this.name = "DriveUnavailable";
  }
};
function inMarker(root, key3) {
  try {
    const value = JSON.parse(readFileSync3(markerFile(root), "utf8"))[key3];
    return typeof value === "string" && value ? value : null;
  } catch {
    return null;
  }
}
var readMarker = (root) => inMarker(root, "id");
var readEdition = (root) => inMarker(root, "edition");
function writeMarker(root, id, edition = null) {
  const dir = join3(root, MARKER_DIR);
  if (!existsSync4(dir))
    mkdirSync4(dir);
  const tmp = join3(dir, "library.json.tmp");
  writeFileSync2(tmp, JSON.stringify({ id, ...edition && { edition } }) + "\n", { flush: true });
  renameSync3(tmp, markerFile(root));
  for (const made of [dir, root, dirname3(root)])
    certainNow(made);
}
function removeMarker(root) {
  rmSync3(join3(root, MARKER_DIR), { recursive: true, force: true });
}
var sameId = (a, b) => !!a && !!b && a.toLowerCase() === b.toLowerCase();
var FAT = 19780;
var EXFAT = 538032816;
var CHANGING_INODES = /* @__PURE__ */ new Set([FAT, EXFAT, 1702057286, 4283649346, 4266872130]);
function diskFacts(path) {
  try {
    const type = Number(statfsSync3(path).type) >>> 0;
    return { stableInodes: !CHANGING_INODES.has(type), timeSlackMs: type === FAT ? 2e3 : type === EXFAT ? 20 : 1 };
  } catch {
    return { stableInodes: true, timeSlackMs: 1 };
  }
}
function diskSpace(path) {
  try {
    const s = statfsSync3(path);
    return { freeBytes: Number(s.bavail) * Number(s.bsize), totalBytes: Number(s.blocks) * Number(s.bsize) };
  } catch {
    return null;
  }
}
function reserveFor(totalBytes) {
  return Math.min(1e10, totalBytes / 10, Math.max(2e9, totalBytes / 20));
}
var REMOVABLE = ["/run/media", "/media", "/mnt", "/var/mnt", "/var/media", "/Volumes"];
function driveName(path) {
  const parts = path.split("/").filter(Boolean);
  if (path.startsWith("/run/media/"))
    return parts[3] ?? null;
  const root = REMOVABLE.find((r) => path.startsWith(r + "/"));
  if (!root)
    return null;
  const rest = path.slice(root.length + 1).split("/").filter(Boolean);
  if (root.endsWith("media") && rest.length > 1 && process.env.USER && rest[0] === process.env.USER)
    return rest[1];
  return rest[0] ?? null;
}
function mountOf(path, table) {
  let found2 = null;
  for (const line of table.split("\n")) {
    const [here, there] = line.split(" - ").map((half) => half.split(" ").map((p) => p.replace(/\\([0-7]{3})/g, (_, oct) => String.fromCharCode(parseInt(oct, 8)))));
    if (!there)
      continue;
    const mount = { point: here[4], root: here[3], source: there[1], type: there[0] };
    if (inside(path, mount.point) && (!found2 || mount.point.length >= found2.point.length))
      found2 = mount;
  }
  return found2;
}
function mounts() {
  try {
    return readFileSync3("/proc/self/mountinfo", "utf8");
  } catch {
    return "";
  }
}
function isOneDisk(a, b) {
  if (statSync2(a).dev === statSync2(b).dev)
    return true;
  const table = mounts();
  const [one, other] = [a, b].map((path) => mountOf(realPath(path), table)?.point);
  return one !== void 0 && one === other;
}
function canBeRenamed(folder, into) {
  return statSync2(folder).dev === statSync2(into).dev || isApart(folder) && isOneDisk(folder, into);
}
function isPluggedIn(path) {
  const mount = mountOf(realPath(path), mounts());
  return !!mount && mount.source.startsWith("/dev/") && existsSync4(mount.source);
}
function isBroken(path) {
  try {
    statSync2(path);
    return false;
  } catch (e) {
    return e.code === "EIO" && isPluggedIn(path);
  }
}
function isOwnDisk(path) {
  try {
    return lstatSync3(path).isSymbolicLink() || statSync2(path).dev !== statSync2(dirname3(path)).dev;
  } catch {
    return false;
  }
}
function ownDisk(path) {
  if (!isOwnDisk(path))
    return null;
  try {
    const at = realpathSync(path);
    const mount = mountOf(at, mounts());
    return mount ? `${diskId(mount.source)} ${join3(mount.root, relative(mount.point, at))}` : at;
  } catch {
    return null;
  }
}
function diskId(source) {
  const ids = "/dev/disk/by-uuid";
  try {
    const device2 = realpathSync(source);
    return readdirSync2(ids).find((id) => realpathSync(join3(ids, id)) === device2) ?? source;
  } catch {
    return source;
  }
}
function onMissingDrive(path) {
  const root = REMOVABLE.find((r) => path.startsWith(r + "/"));
  if (!root || process.platform !== "linux")
    return false;
  return !mountOf(path, mounts())?.point.startsWith(root + "/");
}
var LibraryRoot = class {
  root;
  defaultRoot;
  store;
  apart;
  seen = null;
  constructor(root, defaultRoot2, store, apart = false) {
    this.root = root;
    this.defaultRoot = defaultRoot2;
    this.store = store;
    this.apart = apart;
  }
  get id() {
    return this.store.getMeta(ID_KEY);
  }
  there() {
    return this.isMarked() && !this.missing;
  }
  get missing() {
    for (const n of this.store.ownDisks()) {
      if (n.leaves !== null && !this.store.subtree(n.id).some((c) => c.isLocal && c.id !== n.id))
        continue;
      const path = this.pathOf(n);
      if (isDir(path) ? !isOwnDisk(path) && this.isBeneath(n, path) : !isGone(path) && !isBroken(path))
        return path;
    }
    return null;
  }
  pathOf(n) {
    return join3(this.root, ...this.store.path(n.id).map(sanitize));
  }
  isMarked() {
    let sig;
    try {
      const s = statSync2(markerFile(this.root));
      sig = `${s.dev}:${s.ino}:${s.mtimeMs}:${s.size}`;
    } catch {
      this.seen = null;
      return false;
    }
    if (sig === this.seen)
      return true;
    if (!sameId(readMarker(this.root), this.id))
      return false;
    this.seen = sig;
    return true;
  }
  open(starting = false) {
    if (this.there())
      return this.remember();
    const found2 = readMarker(this.root);
    if (found2 && this.id)
      return false;
    if (found2) {
      this.is(found2);
      return this.there() && this.remember();
    }
    if (this.holdsOurFiles())
      return this.mark();
    if (this.root !== this.defaultRoot || !starting || this.store.getMeta(SEPARATE_KEY))
      return false;
    try {
      if (this.apart)
        makeApart(this.root);
      else
        mkdirSync4(this.root, { recursive: true });
      if (!readdirSync2(this.root).length)
        this.nothingIsHere();
      else if (this.id)
        return false;
    } catch {
      return false;
    }
    return this.mark();
  }
  nothingIsHere() {
    this.store.transaction(() => {
      for (const n of this.store.allNodes())
        if (n.isLocal)
          this.store.setNotHere(n.id);
    });
  }
  mark() {
    const id = this.id ?? randomUUID();
    try {
      writeMarker(this.root, id);
    } catch {
      return false;
    }
    this.is(id);
    return this.there() && this.remember();
  }
  is(id) {
    this.store.transaction(() => {
      this.store.setMeta(NAME_KEY, basename2(this.defaultRoot));
      this.store.setMeta(ID_KEY, id);
    });
  }
  renewEdition() {
    if (this.store.marks !== this.renewedAt)
      this.newEdition();
  }
  renewedAt = -1;
  newEdition() {
    const { marks } = this.store;
    const edition = randomUUID();
    writeMarker(this.root, this.id, edition);
    this.store.setMeta(EDITION_KEY, edition);
    this.renewedAt = marks;
  }
  agree() {
    if (readEdition(this.root) === this.store.getMeta(EDITION_KEY))
      return;
    this.store.transaction(() => {
      for (const n of this.store.allNodes())
        if (n.kind === "file" && n.isLocal && isGone(this.pathOf(n)))
          this.store.setNotHere(n.id);
      this.store.forgetFolders();
    });
    try {
      this.newEdition();
    } catch {
    }
  }
  remember() {
    this.agree();
    let separate = false;
    try {
      separate = !isOneDisk(this.root, dirname3(this.root));
    } catch {
    }
    if (!!this.store.getMeta(SEPARATE_KEY) !== separate)
      this.store.setMeta(SEPARATE_KEY, separate ? "1" : null);
    return true;
  }
  holdsOurFiles() {
    if (!hasEntries(this.root))
      return false;
    const { looked, found: found2 } = this.sample(this.store.allNodes());
    return looked > 0 && found2 * 2 >= looked;
  }
  isBeneath(folder, path) {
    const { looked, found: found2, newest } = this.sample(this.store.subtree(folder.id));
    const touched = Math.max(newest, statSync2(path, { throwIfNoEntry: false })?.ctimeMs ?? 0);
    return looked > 0 && (found2 * 2 < looked || touched < folder.ownDiskSince);
  }
  sample(nodes) {
    const files = nodes.filter((n) => n.kind === "file" && n.isLocal && n.local && n.leaves === null);
    const step = Math.max(1, Math.floor(files.length / 40));
    let looked = 0;
    let found2 = 0;
    let newest = 0;
    for (let i = 0; i < files.length; i += step) {
      looked++;
      try {
        const path = this.pathOf(files[i]);
        const s = statSync2(path);
        const was = files[i].local;
        newest = Math.max(newest, s.ctimeMs);
        if (s.size === was.size && Math.abs(s.mtimeMs - was.mtimeMs) <= diskFacts(path).timeSlackMs)
          found2++;
      } catch {
      }
    }
    return { looked, found: found2, newest };
  }
};
function isGone(path) {
  try {
    lstatSync3(path);
    return false;
  } catch (e) {
    return ["ENOENT", "ENOTDIR", "ENAMETOOLONG"].includes(e.code);
  }
}
function hasEntries(dir) {
  try {
    return readdirSync2(dir).length > 0;
  } catch {
    return false;
  }
}
function currentRoot(paths2, store) {
  return store.getMeta(LOCATION_KEY) ?? defaultRoot(paths2, store);
}
function defaultRoot(paths2, store) {
  const name = store.getMeta(NAME_KEY);
  if (paths2.home && name)
    return join3(paths2.home, name);
  return store.getMeta(ID_KEY) || store.cursor !== null ? formerRoot(paths2) : paths2.root;
}
var formerRoot = (paths2) => paths2.home ? join3(paths2.home, FORMER_NAME) : paths2.root;
function savedRoot(paths2) {
  try {
    const at = JSON.parse(readFileSync3(settingsFile(paths2), "utf8")).driveLocation;
    return typeof at === "string" && isAbsolute2(at) ? at : formerRoot(paths2);
  } catch {
    return paths2.root;
  }
}
function rememberLocation(store, paths2, root, id) {
  const usual = defaultRoot(paths2, store);
  store.setMeta(LOCATION_KEY, root === usual ? null : root);
  store.setMeta(NAME_KEY, basename2(usual));
  store.setMeta(ID_KEY, id);
  store.setMeta(SEPARATE_KEY, null);
}
function makeLibrary(path, paths2) {
  if (paths2.apart && isOneDisk(dirname3(path), paths2.state))
    makeApart(path);
  else if (!existsSync4(path))
    mkdirSync4(path);
}
function saveSettings(store, paths2) {
  const at = currentRoot(paths2, store);
  const file = settingsFile(paths2);
  mkdirSync4(paths2.state, { recursive: true, mode: 448 });
  writeFileSync2(`${file}.tmp`, JSON.stringify({ ...at === formerRoot(paths2) ? {} : { driveLocation: at }, libraryId: store.getMeta(ID_KEY) }, null, 2) + "\n");
  renameSync3(`${file}.tmp`, file);
}
function locationState(root, defaultPath, available, missing = null) {
  return { path: root, defaultPath, isDefault: root === defaultPath, available, drive: driveName(root), missing };
}
function realPath(path, links = 40) {
  const p = resolve2(path);
  try {
    return realpathSync(p);
  } catch {
    const up = dirname3(p);
    if (up === p)
      return p;
    const at = join3(realPath(up, links), basename2(p));
    try {
      const to = readlinkSync(at);
      return links ? realPath(resolve2(dirname3(at), to), links - 1) : at;
    } catch {
      return at;
    }
  }
}
var inside = (path, dir) => path === dir || path.startsWith(dir === sep2 ? sep2 : dir + sep2);
function isDir(path) {
  try {
    return statSync2(path).isDirectory();
  } catch {
    return false;
  }
}
async function walk(root, visit, stop = () => {
}) {
  let n = 0;
  const into = async (rel) => {
    for (const name of readdirSync2(join3(root, ...rel))) {
      if (++n % 400 === 0)
        await new Promise((r) => setImmediate(r));
      stop();
      const at = [...rel, name];
      const st = lstatSync3(join3(root, ...at));
      visit(at, st);
      if (st.isDirectory())
        await into(at);
    }
  };
  await into([]);
}
async function planLocation(picked, paths2, store, sourceThere) {
  if (!picked || !isAbsolute2(picked))
    throw new Error("Choose a folder.");
  const chosen = realPath(picked);
  const now = currentRoot(paths2, store);
  const current = realPath(now);
  const usual = defaultRoot(paths2, store);
  const standard = realPath(usual);
  const id = store.getMeta(ID_KEY);
  if (onMissingDrive(chosen))
    throw new Error("That drive isn't plugged in.");
  if (chosen !== standard && !isDir(chosen))
    throw new Error("That folder isn't there any more.");
  if (sourceThere && inside(chosen, current)) {
    throw new Error(chosen === current ? `${DRIVE} is already there.` : `That folder is inside ${DRIVE}. Choose one outside it.`);
  }
  const itself = chosen === standard || DRIVE_FOLDERS.includes(basename2(chosen));
  const [asCalled, former] = DRIVE_FOLDERS.map((name) => join3(resolve2(picked), name));
  const isFormer = !sourceThere && !existsSync4(asCalled) && sameId(readMarker(former), id);
  const path = chosen === standard ? usual : itself ? resolve2(picked) : isFormer ? former : asCalled;
  const real = realPath(path);
  if (sourceThere && real === current)
    throw new Error(`${DRIVE} is already there.`);
  for (const own of [paths2.state, paths2.deleted, paths2.runtime]) {
    if (inside(real, realPath(own)))
      throw new Error(`That folder holds ${DRIVE}'s own records. Choose another one.`);
  }
  if (inside(current, real) && sourceThere)
    throw new Error(`${DRIVE} is inside that folder. Choose another one.`);
  let action = sourceThere ? "move" : "fresh";
  if (existsSync4(path)) {
    if (!isDir(path))
      throw new Error(`There is already a file called \u201C${basename2(path)}\u201D there.`);
    if (!sourceThere && sameId(readMarker(path), id))
      action = "use";
    else if (readdirSync2(path).length)
      throw new Error(`There is already a folder called \u201C${basename2(path)}\u201D there with other files in it. Choose another place, or move that folder away first.`);
  }
  const parent = dirname3(path);
  const probe = join3(parent, `.aquarius-drive-test-${randomUUID().slice(0, 8)}`);
  let foldsCase = false;
  let strictNames = false;
  try {
    accessSync(parent, constants.W_OK);
    mkdirSync4(probe);
    writeFileSync2(join3(probe, "a"), "a");
    foldsCase = existsSync4(join3(probe, "A"));
    try {
      writeFileSync2(join3(probe, 'b:"?'), "b");
    } catch {
      strictNames = true;
    }
  } catch {
    throw new Error(`${DRIVE} can't write in that folder. Choose another one.`);
  } finally {
    rmSync3(probe, { recursive: true, force: true });
  }
  const fs = statfsSync3(parent);
  const freeBytes = Number(fs.bavail) * Number(fs.bsize);
  let neededBytes = 0;
  let fileCount = 0;
  let sameDisk = false;
  const names = [];
  const count = (rel, size, isFile) => {
    if (rel[0] === MARKER_DIR)
      return;
    names.push(rel.join("/"));
    if (isFile) {
      fileCount++;
      neededBytes += size;
    }
  };
  if (action === "move") {
    sameDisk = canBeRenamed(current, parent);
    await walk(current, (rel, st) => count(rel, st.size, st.isFile()));
  } else {
    for (const n of store.allNodes())
      if (n.isKept)
        count(store.path(n.id).map(sanitize), n.sizeBytes, n.kind === "file");
  }
  if (action !== "use" && !sameDisk && neededBytes * 1.01 + 64 * 1024 * 1024 > freeBytes) {
    throw new Error(`There isn't enough space there: ${DRIVE} needs ${gb(neededBytes)} and ${gb(freeBytes)} is free.`);
  }
  if (strictNames) {
    const bad = names.find((n) => NOT_EVERYWHERE.test(n) || /[. ](\/|$)/.test(n));
    if (bad)
      throw new Error(`That disk can't hold a name like \u201C${bad.split("/").pop()}\u201D. Rename it, or choose a disk formatted for Linux or Mac.`);
  }
  if (foldsCase) {
    const seen = /* @__PURE__ */ new Map();
    for (const n of names) {
      const other = seen.get(n.toLowerCase());
      if (other !== void 0 && other !== n)
        throw new Error(`That disk can't keep \u201C${other}\u201D and \u201C${n}\u201D apart. Rename one of them first.`);
      seen.set(n.toLowerCase(), n);
    }
  }
  const warnings = [];
  const drive = driveName(path);
  if (!itself && readdirSync2(chosen).some((n) => !n.startsWith(".") && n !== "lost+found" && !DRIVE_FOLDERS.includes(n))) {
    warnings.push(`That folder has other files in it. They stay as they are and don't sync; ${DRIVE} gets its own folder inside.`);
  }
  if (drive)
    warnings.push(`Syncing pauses whenever \u201C${drive}\u201D isn't connected, and picks up again when it is.`);
  if (strictNames)
    warnings.push(`This disk can't hold names with : ? " * < > or |. Files named like that on your other devices won't download here.`);
  if (Number(fs.type) === 16914836)
    warnings.push("This folder is kept in memory and is emptied when the computer restarts.");
  return { action, path, drive, sameDisk, neededBytes, freeBytes, fileCount, warnings };
}
function gb(bytes) {
  return bytes >= 1e9 ? `${(bytes / 1e9).toFixed(1)} GB` : `${Math.max(1, Math.round(bytes / 1e6))} MB`;
}
function diskPaths(store) {
  const byId = new Map(store.allNodes().map((n) => [n.id, n]));
  const memo = /* @__PURE__ */ new Map();
  const rel = (n) => {
    const known = memo.get(n.id);
    if (known !== void 0)
      return known;
    const parent = n.parentId ? byId.get(n.parentId) : null;
    const path = parent ? `${rel(parent)}/${sanitize(n.name)}` : sanitize(n.name);
    memo.set(n.id, path);
    return path;
  };
  return new Map([...byId.values()].map((n) => [rel(n), n]));
}

// src/signin.ts
var SignInError = class extends Error {
  status;
  constructor(status2, message) {
    super(message);
    this.status = status2;
  }
};
var noAnswer = (server) => new SignInError(502, `The Drive at ${server} doesn't answer. Is its computer on, and in the same network?`);
var deviceNameOr = (name) => String(name ?? "").trim() || hostname().split(".")[0];
async function askServer(server, email, password, name) {
  const deviceName2 = deviceNameOr(name);
  const api = new DriveApi(server);
  try {
    const { token, deviceId } = await api.login(email, password, { name: deviceName2, platform: "linux" });
    if (deviceId)
      return { server: api.baseUrl, email, token, deviceId, deviceName: deviceName2 };
  } catch (e) {
    if (isApiError(e) && e.status === 401)
      throw new SignInError(401, "Wrong email or password.");
    if (isApiError(e) && e.status === 429)
      throw new SignInError(429, "The password was wrong too many times. Try again in ten minutes.");
    throw noAnswer(server);
  }
  throw new SignInError(502, "The server didn't register this computer. Is it up to date?");
}
function signIn(store, paths2, session, choose = false) {
  const before2 = loadSession(sessionFile(paths2));
  try {
    takeRecords(store, paths2, session);
    if (choose && store.cursor === null)
      store.askFirst();
    if (!choose && store.mustChoose)
      store.keepEverything();
    saveSession(sessionFile(paths2), session);
    rmSync4(askFile(paths2), { force: true });
  } catch (e) {
    void retire(session);
    throw e;
  }
  if (before2 && before2.deviceId !== session.deviceId)
    void retire(before2, session);
}
function signOut(paths2) {
  const session = loadSession(sessionFile(paths2));
  clearSession(sessionFile(paths2));
  if (session)
    void retire(session);
}
function takeRecords(store, paths2, session) {
  const id = accountId(session.token);
  if (!id)
    return;
  const was = store.account;
  if (was && was.id !== id) {
    const library = new LibraryRoot(currentRoot(paths2, store), defaultRoot(paths2, store), store);
    const isThere = library.open() || library.missing !== null;
    if (was.email.toLowerCase() === session.email.toLowerCase())
      store.setMeta("merge", "1");
    else if (isThere && store.hasAnyHere()) {
      throw new SignInError(409, `The Drive folder on this computer, ${library.root}, belongs to ${was.email}. Sign in with that account. To use another one here, first give that folder another name.`);
    } else {
      const libraryId = library.id;
      store.clear();
      if (isThere && libraryId)
        rememberLocation(store, paths2, library.root, libraryId);
    }
  }
  store.setAccount({ id, email: session.email });
}
function accountId(token) {
  try {
    return JSON.parse(Buffer.from(token.split(".")[1], "base64url").toString("utf8")).sub ?? null;
  } catch {
    return null;
  }
}
async function retire(old, now) {
  for (const { server, token } of now ? [old, now] : [old]) {
    try {
      return await new DriveApi(server, token).removeDevice(old.deviceId);
    } catch {
    }
  }
}

// src/asking.ts
var [SOON_MS, SELDOM_MS] = [10 * 6e4, 3e4];
var LOOKS_MS = 6e4;
var Asking = class {
  file;
  o;
  ask = null;
  now = { link: "", state: "waiting", why: null };
  since = 0;
  isFromBefore = false;
  timer = null;
  turn = 0;
  constructor(file, o) {
    this.file = file;
    this.o = o;
  }
  get status() {
    if (!this.ask)
      return null;
    const { server, email, expiresAt } = this.ask;
    return { server, email, expiresAt, ...this.now };
  }
  async start({ server, name, account, choose }) {
    const turn = ++this.turn;
    const deviceName2 = deviceNameOr(name);
    const api = new DriveApi(server);
    let ask;
    try {
      const asked = await api.ask({ device: { name: deviceName2, platform: "linux" }, account });
      ask = { server: api.baseUrl, ...asked, email: account?.email ?? null, deviceName: deviceName2, choose: choose === true };
    } catch (e) {
      throw whyNot(e, server, account?.email);
    }
    const link = await linkOf(ask);
    if (turn !== this.turn)
      return withdraw(ask);
    this.drop();
    if (account)
      saveFile(this.file, ask);
    this.begin(ask, link);
  }
  async resume() {
    if (!existsSync5(this.file))
      return;
    const turn = this.turn;
    try {
      const ask = JSON.parse(readFileSync4(this.file, "utf8"));
      const link = await linkOf(ask);
      if (turn !== this.turn)
        return;
      this.begin(ask, link);
      this.isFromBefore = true;
    } catch (e) {
      this.o.log(`can't go on asking: ${String(e)}`);
      this.forget();
    }
  }
  stop() {
    this.turn++;
    if (this.drop())
      this.o.changed();
  }
  drop() {
    this.end();
    const ask = this.ask;
    if (!ask)
      return false;
    this.ask = null;
    this.forget();
    if (["waiting", "away"].includes(this.now.state))
      withdraw(ask);
    return true;
  }
  end() {
    if (this.timer)
      clearTimeout(this.timer);
    this.timer = null;
  }
  begin(ask, link) {
    this.ask = ask;
    this.isFromBefore = false;
    this.since = Date.now();
    this.now = { link, state: "waiting", why: null };
    this.o.log(`asking ${ask.server} ${ask.email ? "for an account" : "to be let in"}`);
    this.o.changed();
    this.lookSoon(ask);
  }
  lookSoon(ask) {
    const wait2 = ask.email && Date.now() - this.since > SOON_MS ? SELDOM_MS : this.o.everyMs ?? 2e3;
    this.timer = setTimeout(() => void this.look(ask), wait2);
  }
  async look(ask) {
    const [answer, link] = await Promise.all([howItStands(ask), linkOf(ask)]);
    const { state = "away", email, token, deviceId } = answer ?? {};
    if (state === "yes")
      return this.takeIn(ask, { server: ask.server, email, token, deviceId, deviceName: ask.deviceName });
    if (this.ask !== ask)
      return;
    if (state === "waiting" || state === "away")
      this.lookSoon(ask);
    else {
      this.forget();
      this.tell(ask, state);
    }
    if (state !== this.now.state || link !== this.now.link) {
      this.now = { link, state, why: null };
      this.o.changed();
    }
  }
  async takeIn(ask, session) {
    if (this.ask !== ask)
      return void retire(session);
    try {
      await this.o.signIn(session, ask.choose);
      this.now = { ...this.now, state: "over" };
      this.stop();
      this.tell(ask, "yes");
    } catch (e) {
      if (this.ask !== ask)
        return;
      this.now = { ...this.now, state: "failed", why: e instanceof Error ? e.message : String(e) };
      this.forget();
      this.tell(ask, "failed");
      this.o.changed();
    }
  }
  tell({ email }, state) {
    if (email && (this.isFromBefore || Date.now() - this.since > LOOKS_MS))
      this.o.answered?.(email, state);
  }
  forget() {
    if (existsSync5(this.file))
      unlinkSync2(this.file);
  }
};
var linkOf = async ({ server, id }) => `${await forOthers(server)}/in/${id}`;
var withdraw = ({ server, id, secret }) => void new DriveApi(server, secret).withdrawAsk(id).catch(() => {
});
async function howItStands({ server, id, secret }) {
  try {
    return await new DriveApi(server, secret).askState(id);
  } catch (e) {
    return isApiError(e) && e.isGone ? { state: "over" } : null;
  }
}
function whyNot(e, server, email) {
  if (!isApiError(e) || e.status >= 500)
    return noAnswer(server);
  if (e.status === 404)
    return new SignInError(501, "This Drive can't be asked yet, because its server needs an update. Sign in with your email and password.");
  if (e.status === 429)
    return new SignInError(429, "Too many are asking this Drive already. Try again in a few minutes.");
  if (e.code === "taken")
    return new SignInError(409, `There is an account for ${email} already. Sign in with its password.`);
  return new SignInError(e.status, e.words);
}

// src/daemon.ts
import { mkdirSync as mkdirSync8, renameSync as renameSync7, writeFileSync as writeFileSync5 } from "node:fs";
import { dirname as dirname9, relative as relative6, sep as sep6 } from "node:path";

// src/engine.ts
import { EventEmitter } from "node:events";
import { accessSync as accessSync2, constants as constants2, lstatSync as lstatSync4, mkdirSync as mkdirSync5, readdirSync as readdirSync3, renameSync as renameSync4, statSync as statSync3, writeFileSync as writeFileSync3 } from "node:fs";
import { basename as basename5, dirname as dirname5, isAbsolute as isAbsolute3, join as join6, relative as relative3, resolve as resolve3, sep as sep4 } from "node:path";

// src/dying.ts
import { execFile } from "node:child_process";
import { realpathSync as realpathSync2 } from "node:fs";
import { basename as basename3 } from "node:path";
var output = (program, ...args) => new Promise((done) => execFile(program, args, { timeout: 2e4, maxBuffer: 2 ** 26 }, (_error, out) => done(out)));
function deviceName(source) {
  try {
    return basename3(realpathSync2(source));
  } catch {
    return basename3(source);
  }
}
async function hidesFiles(folder) {
  const mount = mountOf(realPath(folder), mounts());
  if (!mount || !["vfat", "msdos"].includes(mount.type))
    return false;
  const since = (await output("systemctl", "show", "--timestamp=unix", "--property=ActiveEnterTimestamp", "--value", mount.point)).trim();
  const notes = await output("journalctl", "-kq", "-o", "cat", ...since ? [`--since=${since}`] : []);
  return notes.split("\n").some((note) => note.startsWith(`FAT-fs (${deviceName(mount.source)}): `) && /failed|error/i.test(note));
}

// src/lanes.ts
var LARGE = 32 * 1024 * 1024;
var Hand = class {
  file;
  bytes = 0;
  isOver = false;
  abort = new AbortController();
  constructor(file) {
    this.file = file;
  }
  get signal() {
    return this.abort.signal;
  }
  breakOff() {
    this.abort.abort();
  }
};
var amountOf = (files) => ({ files: files.length, bytes: files.reduce((n, f) => n + f.sizeBytes, 0) });
var sum = (all) => ({ files: all.reduce((n, a) => n + a.files, 0), bytes: all.reduce((n, a) => n + a.bytes, 0) });
var Lane = class {
  traffic;
  takes;
  isAsked = false;
  isUrgent = false;
  isStopped = false;
  running = null;
  hand = null;
  toGo = amountOf([]);
  left = [];
  runs = 0;
  constructor(traffic, takes) {
    this.traffic = traffic;
    this.takes = takes;
  }
  ask(now) {
    if (this.isStopped)
      return;
    this.isAsked = true;
    this.isUrgent ||= now;
    this.running ??= this.loop();
    this.running.catch(() => void 0);
  }
  get isRunning() {
    return this.running !== null;
  }
  async done() {
    await this.running;
  }
  async loop() {
    try {
      while (this.isAsked && !this.isStopped) {
        this.isAsked = this.isUrgent = false;
        const due = (await this.traffic.due()).filter(this.takes).sort((a, b) => Number(!!b.isFirst) - Number(!!a.isFirst) || a.sizeBytes - b.sizeBytes);
        this.toGo = amountOf(due);
        const left = [];
        let isStuck = false;
        for (const [i, file] of due.entries()) {
          if (this.isStopped || this.isUrgent || this.isAsked && i > due.length / 100)
            break;
          const outcome = await this.carry(file);
          isStuck = outcome === "stop";
          if (isStuck)
            break;
          if (outcome === "left")
            left.push(file);
          this.toGo = { files: this.toGo.files - 1, bytes: this.toGo.bytes - file.sizeBytes };
        }
        if (isStuck || this.isAsked)
          continue;
        this.left = left;
        this.runs++;
      }
    } finally {
      this.running = null;
      this.traffic.changed();
    }
  }
  async carry(file) {
    this.hand = new Hand(file);
    this.traffic.changed();
    try {
      return await this.traffic.carry(this.hand);
    } finally {
      this.hand = null;
    }
  }
  async stop() {
    this.isStopped = true;
    this.hand?.breakOff();
    await this.running?.catch(() => void 0);
  }
};
var Lanes = class {
  traffic;
  lanes;
  constructor(traffic, large = LARGE) {
    this.traffic = traffic;
    const isLarge = (f) => f.sizeBytes >= large;
    const kinds = [(f) => !isLarge(f), (f) => isLarge(f) && !f.isFirst, (f) => isLarge(f) && !!f.isFirst];
    this.lanes = kinds.map((takes) => new Lane({ due: () => this.due(), carry: traffic.carry, changed: traffic.changed }, takes));
  }
  together = null;
  due() {
    return this.together ? this.together.due ??= this.traffic.due() : this.traffic.due();
  }
  ask(now = false) {
    this.together = {};
    for (const l of this.lanes)
      l.ask(now);
    this.together = null;
  }
  get isRunning() {
    return this.lanes.some((l) => l.isRunning);
  }
  async done() {
    await Promise.all(this.lanes.map((l) => l.done()));
  }
  get hands() {
    return this.lanes.flatMap((l) => l.hand ?? []);
  }
  get toGo() {
    return sum(this.lanes.map((l) => l.toGo));
  }
  get left() {
    return this.lanes.flatMap((l) => l.left);
  }
  get runs() {
    return this.lanes.reduce((n, l) => n + l.runs, 0);
  }
  drop(still) {
    for (const h of this.hands)
      if (!still(h.file))
        h.breakOff();
  }
  async stop() {
    await Promise.all(this.lanes.map((l) => l.stop()));
  }
};

// src/fetch.ts
var MINUTE = 6e4;
var key = (f) => `${f.id}@${f.versionId} ${f.path}`;
var Fetcher = class {
  jobs;
  lanes;
  gaveUp = /* @__PURE__ */ new Set();
  later = /* @__PURE__ */ new Map();
  constructor(jobs, large = LARGE) {
    this.jobs = jobs;
    const isLeftAlone = (f) => this.gaveUp.has(key(f)) || (this.later.get(key(f))?.until ?? 0) > Date.now();
    this.lanes = new Lanes({
      due: async () => (await jobs.due()).filter((f) => !isLeftAlone(f) && !this.isComing(f)),
      carry: (hand) => this.carry(hand),
      changed: () => jobs.changed()
    }, large);
  }
  ask(again = false, now = false) {
    if (again)
      this.gaveUp.clear();
    this.lanes.ask(now);
  }
  get isRunning() {
    return this.lanes.isRunning;
  }
  done() {
    return this.lanes.done();
  }
  isComing(file, hand) {
    return this.lanes.hands.some((h) => h !== hand && !h.isOver && h.file.id === file.id && h.file.versionId === file.versionId);
  }
  async carry(hand) {
    const { file } = hand;
    if (this.isComing(file, hand))
      return "done";
    const begun = this.lanes.hands.filter((h) => h !== hand).reduce((n, h) => n + h.file.sizeBytes - h.bytes, 0);
    if (!this.jobs.hasRoom(file.id, file.sizeBytes + begun))
      return "left";
    const temp = this.jobs.tempPath(file.id);
    let came = false;
    try {
      const onProgress = (received) => {
        hand.bytes = received;
        this.jobs.changed();
      };
      const versionId = await this.jobs.download(file, temp, onProgress, hand.signal);
      came = true;
      if (await this.jobs.arrive(file, temp, versionId))
        this.later.delete(key(file));
      else {
        hand.isOver = true;
        const still = (await this.jobs.due()).find((f) => f.id === file.id);
        if (still && key(still) === key(file))
          this.postpone(file);
        if (still?.isFirst && !file.isFirst)
          this.lanes.ask();
      }
    } catch (e) {
      if (hand.signal.aborted)
        return "done";
      if (e instanceof DriveUnavailable)
        throw e;
      if (e?.code === "ENOSPC") {
        if (came)
          this.postpone(file);
        return "left";
      }
      if (!await this.jobs.online())
        return "stop";
      if (came)
        this.postpone(file);
      else
        this.gaveUp.add(key(file));
      await this.jobs.failed(file, e);
    } finally {
      this.jobs.discard(temp);
    }
    return "done";
  }
  postpone(file) {
    const before2 = this.later.get(key(file))?.wait;
    const wait2 = before2 === void 0 ? 0 : Math.min(Math.max(4 * before2, 5 * MINUTE), 24 * 60 * MINUTE);
    this.later.set(key(file), { until: Date.now() + wait2, wait: wait2 });
  }
  forgetTrouble() {
    this.gaveUp.clear();
    this.later.clear();
  }
  get coming() {
    const { files, bytes } = this.lanes.toGo;
    if (!files)
      return null;
    const now = this.lanes.hands.map(({ file, bytes: bytes2 }) => ({ path: this.jobs.pathOf(file.id), name: file.name, receivedBytes: bytes2, totalBytes: file.sizeBytes }));
    return { files, bytes: bytes - now.reduce((n, f) => n + f.receivedBytes, 0), now };
  }
  get underWay() {
    return new Map(this.lanes.hands.map((h) => [h.file.id, h.bytes]));
  }
  get noRoom() {
    const { left } = this.lanes;
    return left.length ? amountOf(left) : null;
  }
  get left() {
    return this.lanes.left.map((f) => f.id);
  }
  get runs() {
    return this.lanes.runs;
  }
  drop(stillWanted) {
    this.lanes.drop((f) => stillWanted(f.id));
  }
  stop() {
    return this.lanes.stop();
  }
};

// src/ignore.ts
var isViewSetting = (name) => name === ".DS_Store" || name === ".directory";
var NAME_RULES = [
  (n) => /\.sw[a-p]$/.test(n) && n.startsWith("."),
  (n) => n.endsWith(".swp") || n.endsWith(".swx"),
  (n) => n === "4913",
  (n) => n.endsWith("~"),
  (n) => n.startsWith(".#"),
  (n) => /^\.~lock\..*#$/.test(n),
  (n) => n.startsWith(".goutputstream-"),
  (n) => n.endsWith(".part"),
  (n) => n.endsWith(".crdownload"),
  (n) => n.endsWith(".tmp"),
  isViewSetting
];
var BETWEEN = /^\.aqsync-[0-9a-f]+\.name\.(.+)$/s;
var isBetweenNames = (name) => BETWEEN.test(name);
var nameBefore = (between) => BETWEEN.exec(between)[1];
var isSetAside = (n) => n === ".Trash" || n.startsWith(".Trash-") || /^\.miracle-[0-9a-f]{8}\.(part$|old\.)/.test(n) || /^\.aqsync-[0-9a-f]+\.part$/.test(n) || isBetweenNames(n);
function isIgnored(components) {
  if (components.length === 0)
    return false;
  if (components[0] === ".drivesync")
    return true;
  if (components.some(isSetAside))
    return true;
  const name = components[components.length - 1];
  return NAME_RULES.some((rule) => rule(name));
}

// src/items.ts
import { basename as basename4, dirname as dirname4, join as join4 } from "node:path";
var Items = class {
  store;
  layout;
  isNew;
  constructor(store, layout, isNew = () => false) {
    this.store = store;
    this.layout = layout;
    this.isNew = isNew;
  }
  isHere(n) {
    return n.isLocal || this.isNew(n.id);
  }
  named(parentId, path) {
    const [dir, name] = [dirname4(path), basename4(path)];
    const exact = this.store.named(parentId, name);
    if (!this.layout.mayHaveOtherNames(path))
      return exact;
    const alike = this.store.alike(parentId, name).filter((n) => sanitize(n.name) !== name && this.layout.takesForOne(path, join4(dir, sanitize(n.name))));
    return [...exact, ...alike];
  }
  at(parentId, path) {
    const exact = this.store.inFolder(parentId, basename4(path));
    if (exact && this.isHere(exact))
      return exact;
    const named = this.named(parentId, path);
    return named.find((n) => this.isHere(n)) ?? named[0] ?? null;
  }
  has(n, path) {
    const [dir, name] = [dirname4(path), basename4(path)];
    const isAlike = (o) => sanitize(o.name) === name || this.layout.takesForOne(path, join4(dir, sanitize(o.name)));
    if (!this.store.alike(n.parentId, name).some((o) => o.id !== n.id && this.isHere(o) && isAlike(o)))
      return true;
    return this.at(n.parentId, join4(dir, this.layout.listedAs(path)))?.id === n.id;
  }
  otherAt(parentId, path, but) {
    const dir = dirname4(path);
    const others = this.store.alike(parentId, basename4(path)).filter((o) => o.id !== but && this.isHere(o));
    if (!others.length || !this.layout.folds(dir))
      return null;
    const placeOf = (o) => join4(dir, sanitize(o.name));
    return others.find((o) => !this.layout.exists(placeOf(o)) || this.layout.takesForOne(placeOf(o), path)) ?? null;
  }
  missingAs(parentId, path) {
    return this.store.alike(parentId, basename4(path)).filter((n) => !this.layout.exists(join4(dirname4(path), sanitize(n.name))));
  }
  to(names) {
    const items = [];
    let path = this.layout.root;
    for (const name of names) {
      path = join4(path, name);
      const item = this.at(items.at(-1)?.id ?? null, path);
      if (!item)
        break;
      items.push(item);
    }
    return items;
  }
  atPath(names) {
    return this.to(names)[names.length - 1] ?? null;
  }
  onRecord(names, items = this.to(names)) {
    return names.map((name, i) => items[i] ? sanitize(items[i].name) : name);
  }
  freeName(parentId, dir, name, also = [], but = null) {
    const it = but === null ? null : this.store.node(but);
    const itsOwn = it?.parentId === parentId && this.isHere(it) ? sanitize(it.name) : null;
    const isTaken = (n) => {
      const wanted = sanitize(n);
      if (wanted !== itsOwn && this.layout.exists(join4(dir, wanted)))
        return true;
      const others = this.store.alike(parentId, wanted).filter((o) => o.id !== but).map((o) => o.name);
      const alike = [...others, ...also].map(sanitize).filter((o) => fold(o) === fold(wanted));
      return alike.includes(wanted) || alike.length > 0 && this.layout.folds(dir);
    };
    return uniqueName(name, { has: isTaken });
  }
  freePath(parentId, dir, name) {
    return join4(dir, sanitize(this.freeName(parentId, dir, name)));
  }
};

// src/look.ts
import { join as join5, relative as relative2, sep as sep3 } from "node:path";

// src/store.ts
import { createRequire as createRequire2 } from "node:module";
var { DatabaseSync } = createRequire2(import.meta.url)("node:sqlite");
var isStale = (n) => n.remoteVersionId !== null && n.remoteVersionId !== n.localVersionId;
var toNode = (r) => ({
  id: r.id,
  parentId: r.parent_id,
  rootId: r.root_id,
  kind: r.kind,
  name: r.name,
  sizeBytes: r.size_bytes,
  remoteVersionId: r.remote_version_id,
  localVersionId: r.local_version_id,
  isLocal: r.is_local === 1,
  isDirty: r.is_dirty === 1,
  local: r.local_mtime === null || r.local_size === null ? null : { mtimeMs: r.local_mtime, size: r.local_size, ino: r.local_ino ?? 0 },
  ino: r.local_ino ?? 0,
  ownDisk: r.own_disk,
  ownDiskSince: r.own_disk_since ?? 0,
  leaseHolder: r.lease_holder,
  pin: r.pin,
  isKept: r.kept === 1,
  leaves: r.leaves,
  changedMs: r.changed_ms
});
function dateOf(dto) {
  const ms = Date.parse(dto.modifiedAt ?? dto.updatedAt ?? "");
  return Number.isNaN(ms) ? null : ms;
}
var Store = class {
  db;
  constructor(file) {
    this.db = new DatabaseSync(file);
    this.db.exec(`
      pragma journal_mode = wal;
      create table if not exists meta (key text primary key, value text);
      create table if not exists nodes (
        id text primary key,
        parent_id text,
        root_id text not null,
        kind text not null,
        name text not null,
        size_bytes integer not null default 0,
        remote_version_id text,
        local_version_id text,
        is_local integer not null default 0,
        is_dirty integer not null default 0,
        local_mtime real,
        local_size integer,
        local_ino integer,
        lease_holder text,
        disk_name text, -- the name as this disk has it (names.ts)
        own_disk text,
        own_disk_since real,
        pin text not null default 'inherit',
        kept integer not null default 1, -- what the pins come to, worked out again whenever one of them or a folder changes
        leaves real,
        may_be_gone real, -- see mayBeGone
        changed_ms real
      );
      create index if not exists nodes_ino on nodes(local_ino);
      create table if not exists half_uploads (
        node_id text primary key,
        representation_id text not null,
        mtime real not null,
        size integer not null,
        ino integer not null
      );
      drop table if exists pending_uploads; -- until 2026-12-28: without a stamp, so they start over
      create table if not exists pending_ops (
        seq integer primary key autoincrement,
        kind text not null,
        node_id text not null,
        arg text
      );
    `);
    const has2 = new Set(this.all("pragma table_info(nodes)").map((c) => c.name));
    if (!has2.has("disk_name"))
      this.db.exec("alter table nodes add column disk_name text");
    for (const column of ["own_disk text", "own_disk_since real", "changed_ms real", "may_be_gone real"])
      if (!has2.has(column.split(" ")[0]))
        this.db.exec(`alter table nodes add column ${column}`);
    if (!has2.has("pin")) {
      this.db.exec("alter table nodes add column pin text not null default 'inherit'");
      this.db.exec("alter table nodes add column kept integer not null default 1");
      this.db.exec("alter table nodes add column leaves real");
    }
    this.db.exec(`
      drop index if exists nodes_parent;
      create index if not exists nodes_place on nodes(parent_id, disk_name);
      create index if not exists nodes_alike on nodes(parent_id, lower(rtrim(disk_name, '.')));
      create index if not exists nodes_letters on nodes(parent_id) where disk_name glob '*[^ -~]*';
      create index if not exists nodes_folders on nodes(parent_id) where kind = 'folder';
      create index if not exists nodes_disks on nodes(id) where own_disk is not null;
      create index if not exists nodes_pins on nodes(id) where pin <> 'inherit';
      create index if not exists nodes_leaving on nodes(id) where leaves is not null;
      create index if not exists nodes_unsure on nodes(id) where may_be_gone is not null;
    `);
    this.transaction(() => {
      for (const n of this.all("select * from nodes where disk_name is null"))
        this.run("update nodes set disk_name = ? where id = ?", sanitize(n.name), n.id);
    });
    for (const { id, may_be_gone } of this.all("select * from nodes where may_be_gone is not null and is_local = 1"))
      this.mayBeGone.set(id, may_be_gone);
    for (const n of this.leaving())
      this.mayBeGone.set(n.id, n.leaves);
  }
  mayBeGone = /* @__PURE__ */ new Map();
  isSeen(id) {
    this.mayBeGone.delete(id);
    this.run("update nodes set may_be_gone = null where id = ? and may_be_gone is not null", id);
  }
  holdOn(ids) {
    for (const id of ids)
      if (this.mayBeGone.has(id))
        this.run("update nodes set may_be_gone = ? where id = ?", this.mayBeGone.get(id), id);
  }
  close() {
    this.db.close();
  }
  statements = /* @__PURE__ */ new Map();
  sql(text) {
    let s = this.statements.get(text);
    if (!s)
      this.statements.set(text, s = this.db.prepare(text));
    return s;
  }
  all(text, ...values) {
    return this.sql(text).all(...values);
  }
  get(text, ...values) {
    return this.sql(text).get(...values);
  }
  run(text, ...values) {
    return Number(this.sql(text).run(...values).changes);
  }
  isInTransaction = false;
  transaction(fn) {
    if (this.isInTransaction)
      return fn();
    this.db.exec("begin immediate");
    this.isInTransaction = true;
    try {
      fn();
      this.db.exec("commit");
    } catch (e) {
      this.db.exec("rollback");
      throw e;
    } finally {
      this.isInTransaction = false;
    }
  }
  getMeta(key3) {
    return this.get("select value from meta where key = ?", key3)?.value ?? null;
  }
  setMeta(key3, value) {
    if (value === null)
      this.run("delete from meta where key = ?", key3);
    else
      this.run("insert into meta (key, value) values (?, ?) on conflict(key) do update set value = excluded.value", key3, value);
  }
  get cursor() {
    return this.getMeta("cursor");
  }
  get lastChange() {
    return JSON.parse(this.getMeta("last_change") ?? "null");
  }
  get lastSent() {
    return JSON.parse(this.getMeta("last_sent") ?? "null");
  }
  setLastSent(sent) {
    this.setMeta("last_sent", JSON.stringify(sent));
  }
  get account() {
    return JSON.parse(this.getMeta("account") ?? "null");
  }
  setAccount(account) {
    this.setMeta("account", JSON.stringify(account));
  }
  clear() {
    this.transaction(() => {
      for (const table of ["nodes", "half_uploads", "pending_ops", "meta"])
        this.db.exec(`delete from ${table}`);
    });
  }
  caughtUp(cursor, last, isAll) {
    this.setMeta("last_change", last && JSON.stringify({ seq: last.seq, rootId: last.rootId, createdAt: last.createdAt }));
    if (isAll)
      this.setMeta("last_sent", null);
    this.setMeta("cursor", cursor);
  }
  node(id) {
    const r = this.get("select * from nodes where id = ?", id);
    return r ? toNode(r) : null;
  }
  children(parentId) {
    return this.all("select * from nodes where parent_id is ? order by name", parentId).map(toNode);
  }
  named(parentId, diskName) {
    return this.all("select * from nodes where parent_id is ? and disk_name = ?", parentId, diskName).map(toNode);
  }
  alike(parentId, diskName) {
    const rows = this.all(`select * from nodes where parent_id is ? and lower(rtrim(disk_name, '.')) = lower(rtrim(?, '.')) and disk_name not glob '*[^ -~]*'
       union all select * from nodes where parent_id is ? and disk_name glob '*[^ -~]*'`, parentId, diskName, parentId);
    return rows.map(toNode).filter((n) => fold(sanitize(n.name)) === fold(diskName));
  }
  diskNames(parentId) {
    return this.all("select disk_name from nodes where parent_id is ?", parentId).map((r) => r.disk_name);
  }
  roots() {
    return this.children(null);
  }
  allNodes() {
    return this.all("select * from nodes").map(toNode);
  }
  hasAnyHere() {
    return this.get("select 1 from nodes where is_local = 1 limit 1") !== void 0;
  }
  notHere() {
    return this.all(`select * from nodes where kind = 'file' and remote_version_id is not null and leaves is null
       and case is_local when 1 then local_version_id is not remote_version_id else kept = 1 end`).map(toNode);
  }
  byInode(ino) {
    if (!ino)
      return [];
    return this.all("select * from nodes where local_ino = ? and is_local = 1 and kind = 'file'", ino).map(toNode);
  }
  foldersByInode(ino) {
    if (!ino)
      return [];
    return this.all("select * from nodes where local_ino = ? and kind = 'folder'", ino).map(toNode);
  }
  setFolderHere(id, ino, ownDisk2) {
    this.mayBeGone.delete(id);
    this.run(`update nodes set is_local = 1, may_be_gone = null, local_ino = ?1, own_disk = ?2, own_disk_since = case when own_disk is ?2 then own_disk_since else ?3 end
       where id = ?4 and kind = 'folder'`, ino, ownDisk2, Date.now(), id);
  }
  ownDisks() {
    return this.all("select * from nodes where own_disk is not null").map(toNode);
  }
  setNotHere(id) {
    this.mayBeGone.delete(id);
    this.run(`update nodes set is_local = 0, is_dirty = 0, local_version_id = null, local_mtime = null, local_size = null, local_ino = null, own_disk = null, leaves = null, may_be_gone = null,
         changed_ms = coalesce(changed_ms, local_mtime) where id = ?`, id);
  }
  forgetFolders() {
    this.run("update nodes set is_local = 0, local_ino = null, own_disk = null where kind = 'folder'");
  }
  foldersNeverHere() {
    const needed = this.neededFolders();
    return this.all("select * from nodes where kind = 'folder' and is_local = 0").map(toNode).filter((n) => n.isKept || needed.has(n.id));
  }
  get keepsNew() {
    return this.getMeta("keeps_new") !== "0";
  }
  setKeepsNew(yes) {
    this.transaction(() => {
      for (const root of this.roots())
        if (root.pin === "inherit")
          this.pin(root.id, root.isKept ? "keepDownloaded" : "onlineOnly");
      this.setMeta("keeps_new", yes ? null : "0");
    });
  }
  get mustChoose() {
    return this.getMeta("must_choose") !== null;
  }
  askFirst() {
    this.transaction(() => {
      this.setMeta("must_choose", "1");
      this.setMeta("keeps_new", "0");
    });
  }
  pin(id, pin) {
    this.transaction(() => {
      this.run("update nodes set pin = ? where id = ?", pin, id);
      this.workOutKept(id);
    });
  }
  choose(id, pin) {
    const path = this.path(id);
    this.transaction(() => {
      this.run(`with recursive t(id) as (select id from nodes where parent_id = ? union all select n.id from nodes n join t on n.parent_id = t.id)
         update nodes set pin = 'inherit' where pin <> 'inherit' and id in (select id from t)`, id);
      this.formerPins = Object.fromEntries(Object.entries(this.formerPins).filter(([of]) => !path.every((name, i) => name === JSON.parse(of)[i])));
      this.pin(id, pin);
    });
  }
  keepEverything() {
    this.transaction(() => {
      this.holdOn(this.mayBeGone.keys());
      this.run("update nodes set pin = 'inherit', kept = 1, leaves = null where pin <> 'inherit' or kept = 0");
      this.formerPins = {};
      for (const key3 of ["keeps_new", "must_choose"])
        this.setMeta(key3, null);
    });
  }
  keepOnly(ids) {
    this.transaction(() => {
      for (const root of this.roots())
        this.choose(root.id, "onlineOnly");
      for (const id of ids)
        this.pin(id, "keepDownloaded");
      this.setKeepsNew(false);
      this.formerPins = {};
      this.setMeta("must_choose", null);
    });
  }
  marks = 0;
  isKeptIn(parentId) {
    return (parentId ? this.node(parentId)?.isKept : void 0) ?? this.keepsNew;
  }
  workOutKept(id) {
    const node = this.node(id);
    if (!node)
      return;
    if (this.mayBeGone.size)
      this.holdOn(this.subtree(id).map((n) => n.id));
    this.marks += this.run(`with recursive t(id, kept) as (
         select id, case pin when 'keepDownloaded' then 1 when 'onlineOnly' then 0 else ? end from nodes where id = ?
         union all
         select n.id, case n.pin when 'keepDownloaded' then 1 when 'onlineOnly' then 0 else t.kept end from nodes n join t on n.parent_id = t.id)
       update nodes set kept = t.kept,
         leaves = case when t.kept = 0 and is_local = 1 then case kind when 'file' then coalesce(local_mtime, 0) else 0 end end
       from t where nodes.id = t.id and nodes.kept <> t.kept`, this.isKeptIn(node.parentId) ? 1 : 0, id);
  }
  neededFolders() {
    const rows = this.all(`with recursive t(id) as (
         select parent_id from nodes where pin <> 'inherit' and pin = 'keepDownloaded' and parent_id is not null
         union
         select n.parent_id from nodes n join t on n.id = t.id where n.parent_id is not null)
       select id from t`);
    return new Set(rows.map((r) => r.id));
  }
  setLeaving(id, since) {
    this.marks += this.run("update nodes set leaves = ? where id = ? and kept = 0", since, id);
  }
  foldersMadeHere() {
    return this.all("select * from nodes where kind = 'folder' and is_local = 1 and kept = 0 and leaves is null").map(toNode);
  }
  leaving() {
    return this.all("select * from nodes where leaves is not null and is_local = 1").map(toNode);
  }
  get toLeave() {
    const row = this.get("select count(*) as files, coalesce(sum(local_size), 0) as bytes from nodes where leaves is not null and is_local = 1 and kind = 'file'");
    return row.files ? { ...row } : null;
  }
  sums(parentId, noRoom = []) {
    const about = `n.kept, 1 as file, n.size_bytes as bytes, n.is_local * coalesce(n.local_size, 0) as here, n.is_dirty as edited,
      n.leaves is not null and n.is_local = 1 as leaving,
      n.remote_version_id is not null and n.leaves is null and n.is_dirty = 0 and case n.is_local when 1 then n.local_version_id is not n.remote_version_id else n.kept = 1 end as due,
      n.id in (select value from json_each(?)) as stuck,
      n.remote_version_id is not null and n.is_local = 0 as not_here`;
    const join14 = parentId === null ? "join" : "cross join";
    const rows = this.all(`with recursive t(top, id, kept) as (
         select id, id, kept from nodes where parent_id is ? and kind = 'folder'
         union all
         select t.top, n.id, n.kept from nodes n join t on n.parent_id = t.id where n.kind = 'folder')
       select top as id, min(kept) as least, max(kept) as most, sum(file) as files, sum(bytes) as bytes, sum(here) as here, sum(kept * bytes) as keptBytes, sum(edited) as edited,
         sum(leaving) as leaving, sum(leaving * here) as leavingBytes, sum(due) as due, sum(due * bytes) as dueBytes,
         sum(due * stuck) as stuck, sum(due * stuck * bytes) as stuckBytes, sum(not_here) as notHere, sum(not_here * bytes) as notHereBytes,
         sum(not_here * (1 - kept)) as away, sum(not_here * (1 - kept) * bytes) as awayBytes
       from (select top, kept, 0 as file, 0 as bytes, 0 as here, 0 as edited, 0 as leaving, 0 as due, 0 as stuck, 0 as not_here from t
         union all select t.top, ${about} from t ${join14} nodes n on n.parent_id = t.id and n.kind = 'file'
         union all select n.id, ${about} from nodes n where n.parent_id is ? and n.kind = 'file')
       group by top`, parentId, JSON.stringify(noRoom), JSON.stringify(noRoom), parentId);
    const amount = (files, bytes) => ({ files, bytes });
    return new Map(rows.map((r) => [
      r.id,
      {
        id: r.id,
        files: r.files,
        bytes: r.bytes,
        bytesHere: r.here,
        bytesKept: r.keptBytes,
        kept: r.least ? "all" : r.most ? "some" : "none",
        edited: r.edited,
        leaving: amount(r.leaving, r.leavingBytes),
        due: amount(r.due, r.dueBytes),
        noRoom: amount(r.stuck, r.stuckBytes),
        away: amount(r.away, r.awayBytes),
        notHere: amount(r.notHere, r.notHereBytes)
      }
    ]));
  }
  newestIn(folderId, endings, minBytes) {
    const row = this.get(`with recursive t(id) as (select ? union all select n.id from nodes n join t on n.parent_id = t.id where n.kind = 'folder' and n.name not like '.%')
       select n.* from t cross join nodes n on n.parent_id = t.id
       where n.kind = 'file' and n.size_bytes >= ? and n.remote_version_id is not null and n.name not like '.%'
         and exists (select 1 from json_each(?) where n.name like '%.' || value)
       order by n.is_local desc, coalesce(n.changed_ms, n.local_mtime) desc, n.name limit 1`, folderId, minBytes, JSON.stringify(endings));
    return row ? toNode(row) : null;
  }
  get writes() {
    return this.get("select total_changes() as n").n;
  }
  rememberPins(nodes) {
    const pins = this.formerPins;
    for (const n of nodes)
      if (n.pin !== "inherit")
        pins[JSON.stringify(this.path(n.id))] = n.pin;
    this.formerPins = pins;
  }
  get formerPins() {
    return JSON.parse(this.getMeta("former_pins") ?? "{}");
  }
  set formerPins(pins) {
    const has2 = Object.keys(pins).length > 0;
    if (has2 || this.getMeta("former_pins"))
      this.setMeta("former_pins", has2 ? JSON.stringify(pins) : null);
  }
  takeFormerPin(id) {
    const pins = this.formerPins;
    const path = JSON.stringify(this.path(id));
    if (!pins[path])
      return;
    this.pin(id, pins[path]);
    delete pins[path];
    this.formerPins = pins;
  }
  assertOutside(id, parentId) {
    if (parentId && this.isIn(parentId, id))
      throw new Error(`\u201C${this.node(id)?.name}\u201D can't be in itself`);
  }
  applyRemote(dto, rootId) {
    if (dto.kind === "folder")
      this.assertOutside(dto.id, dto.parentId);
    const was = this.node(dto.id);
    this.transaction(() => {
      this.run(`insert into nodes (id, parent_id, root_id, kind, name, disk_name, size_bytes, remote_version_id, lease_holder, kept, changed_ms)
         values (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
         on conflict(id) do update set
           parent_id = excluded.parent_id, root_id = excluded.root_id, kind = excluded.kind,
           name = excluded.name, disk_name = excluded.disk_name, size_bytes = excluded.size_bytes,
           remote_version_id = excluded.remote_version_id, lease_holder = excluded.lease_holder,
           changed_ms = coalesce(excluded.changed_ms, changed_ms)`, dto.id, dto.parentId, rootId, dto.kind, dto.name, sanitize(dto.name), dto.sizeBytes, dto.currentVersionId, dto.lease?.deviceName ?? null, this.isKeptIn(dto.parentId) ? 1 : 0, dateOf(dto));
      if (!was)
        this.takeFormerPin(dto.id);
      else if (was.parentId !== dto.parentId)
        this.workOutKept(dto.id);
    });
  }
  setLocal(id, s) {
    if (!s.isLocal)
      return this.setNotHere(id);
    this.mayBeGone.delete(id);
    this.run("update nodes set local_version_id = ?, is_local = 1, may_be_gone = null, is_dirty = ?, local_mtime = ?, local_size = ?, local_ino = ? where id = ?", s.versionId, s.isDirty ? 1 : 0, s.stamp?.mtimeMs ?? null, s.stamp?.size ?? null, s.stamp?.ino ?? null, id);
  }
  forgetInode(id) {
    this.run("update nodes set local_ino = null where id = ? and kind = 'file'", id);
  }
  setDirty(id, dirty) {
    this.run("update nodes set is_dirty = ? where id = ?", dirty ? 1 : 0, id);
  }
  setRemoteVersion(id, versionId) {
    this.run("update nodes set remote_version_id = ? where id = ?", versionId, id);
  }
  setCurrent(id, versionId, sizeBytes) {
    this.run("update nodes set remote_version_id = ?, size_bytes = ? where id = ?", versionId, sizeBytes, id);
  }
  subtree(id) {
    return this.all(`with recursive t(id, depth) as (select ?, 0 union all select n.id, t.depth + 1 from nodes n join t on n.parent_id = t.id)
       select nodes.* from nodes join t on nodes.id = t.id order by t.depth`, id).map(toNode);
  }
  removeSubtree(id) {
    for (const n of this.subtree(id).reverse())
      this.remove(n.id);
  }
  remove(id) {
    this.run("delete from nodes where id = ?", id);
    this.clearHalfUpload(id);
  }
  setRoot(subtreeOf, rootId) {
    for (const n of this.subtree(subtreeOf))
      this.run("update nodes set root_id = ? where id = ?", rootId, n.id);
  }
  chain(id) {
    const nodes = [];
    let cur = this.node(id);
    while (cur) {
      nodes.unshift(cur);
      cur = cur.parentId ? this.node(cur.parentId) : null;
    }
    return nodes;
  }
  isIn(id, folder) {
    return this.chain(id).some((n) => n.id === folder);
  }
  path(id) {
    return this.chain(id).map((n) => n.name);
  }
  findByPath(components) {
    let parentId = null;
    let found2 = null;
    for (const comp of components) {
      found2 = this.inFolder(parentId, comp);
      if (!found2)
        return null;
      parentId = found2.id;
    }
    return found2;
  }
  inFolder(parentId, diskName) {
    const named = this.named(parentId, diskName);
    return named.find((c) => c.isLocal) ?? named[0] ?? null;
  }
  renameLocal(id, name) {
    this.run("update nodes set name = ?, disk_name = ? where id = ?", name, sanitize(name), id);
  }
  reparentLocal(id, parentId, rootId) {
    this.assertOutside(id, parentId);
    this.transaction(() => {
      this.run("update nodes set parent_id = ? where id = ?", parentId, id);
      this.setRoot(id, rootId);
      this.workOutKept(id);
    });
  }
  addOp(op) {
    this.run("insert into pending_ops (kind, node_id, arg) values (?, ?, ?)", op.kind, op.nodeId, op.arg);
  }
  removeOp(seq) {
    this.run("delete from pending_ops where seq = ?", seq);
  }
  ops() {
    return this.all("select seq, kind, node_id, arg from pending_ops order by seq").map((r) => ({
      seq: r.seq,
      kind: r.kind,
      nodeId: r.node_id,
      arg: r.arg
    }));
  }
  setHalfUpload(h) {
    this.run("insert or replace into half_uploads (node_id, representation_id, mtime, size, ino) values (?, ?, ?, ?, ?)", h.nodeId, h.representationId, h.stamp.mtimeMs, h.stamp.size, h.stamp.ino);
  }
  clearHalfUpload(nodeId) {
    this.run("delete from half_uploads where node_id = ?", nodeId);
  }
  halfUpload(nodeId) {
    const r = this.get("select * from half_uploads where node_id = ?", nodeId);
    return r ? { nodeId, representationId: r.representation_id, stamp: { mtimeMs: r.mtime, size: r.size, ino: r.ino } } : null;
  }
};

// src/look.ts
function look(store, traffic, folder, jobs) {
  const { node, isRoot, path, realPath: realPath2 } = folder;
  const names = folder.names ?? [];
  const isKnown = isRoot || node !== null;
  const parentId = node?.id ?? null;
  const children = isKnown ? store.children(parentId) : [];
  const sums = isKnown ? jobs.sums(parentId) : /* @__PURE__ */ new Map();
  const topOf = (id) => {
    const chain = store.chain(id).map((n) => n.id);
    return isRoot ? chain[0] : chain[chain.indexOf(parentId) + 1 || chain.length];
  };
  const sending = new Map(traffic.sending.map((f) => [f.id, f]));
  const noRoom = new Set(traffic.noRoom);
  const isSending = new Set(traffic.sending.map((f) => topOf(f.id)));
  const received = /* @__PURE__ */ new Map();
  for (const [id, bytes] of traffic.coming)
    received.set(topOf(id), (received.get(topOf(id)) ?? 0) + bytes);
  const unsent = /* @__PURE__ */ new Map();
  for (const file of traffic.newFiles) {
    const [name] = relative2(realPath2, file).split(sep3);
    if (name !== "..")
      unsent.set(name, (unsent.get(name) ?? 0) + 1);
  }
  const markOfFile = (n) => {
    const up = sending.get(n.id);
    if (traffic.waiting.has(n.id))
      return { state: "waiting", holder: traffic.waiting.get(n.id).holder };
    if (up)
      return { state: "sending", doneBytes: up.doneBytes, totalBytes: up.totalBytes };
    if (n.isDirty)
      return { state: "edited" };
    if (n.leaves !== null)
      return { state: "leaving" };
    if (!isStale(n))
      return null;
    if (!n.isLocal && !n.isKept)
      return { state: "away" };
    if (noRoom.has(n.id))
      return { state: "noRoom", totalBytes: n.sizeBytes };
    return { state: "coming", doneBytes: traffic.coming.get(n.id) ?? 0, totalBytes: n.sizeBytes };
  };
  const markOfFolder = (n) => {
    const s = sums.get(n.id);
    const files = s.edited + (unsent.get(sanitize(n.name)) ?? 0);
    if (s.due.files > s.noRoom.files) {
      const totalBytes = s.bytes - s.away.bytes - s.noRoom.bytes;
      const left = s.due.bytes - s.noRoom.bytes - (received.get(n.id) ?? 0);
      return { state: "coming", files: s.due.files - s.noRoom.files, doneBytes: totalBytes - left, totalBytes };
    }
    if (isSending.has(n.id))
      return { state: "sending", files };
    if (files)
      return { state: "edited", files };
    if (s.noRoom.files)
      return { state: "noRoom", files: s.noRoom.files, totalBytes: s.noRoom.bytes };
    if (s.leaving.files)
      return { state: "leaving", files: s.leaving.files, totalBytes: s.leaving.bytes };
    if (s.away.files)
      return { state: "partly", files: s.away.files, totalBytes: s.away.bytes };
    return null;
  };
  const markOfUnknown = (name) => {
    const reason = jobs.whyNever(join5(realPath2, name));
    if (reason)
      return { state: "never", reason };
    if (store.cursor === null)
      return null;
    if (!jobs.isFolder(join5(realPath2, name)))
      return { state: "edited" };
    return unsent.has(name) ? { state: "edited", files: unsent.get(name) } : null;
  };
  const nameHere = (n) => folder.called.get(n.id) ?? sanitize(n.name);
  const byName = /* @__PURE__ */ new Map();
  for (const n of children)
    if (n.isLocal || !byName.has(nameHere(n)))
      byName.set(nameHere(n), n);
  const onDisk = new Set(names);
  const marks = [];
  for (const name of names) {
    const n = byName.get(name);
    const isIt = n && (n.kind === "folder" || n.isLocal || traffic.coming.has(n.id));
    const mark = !isIt ? markOfUnknown(name) : n.kind === "folder" ? markOfFolder(n) : markOfFile(n);
    if (mark)
      marks.push([name, mark]);
  }
  const away = [];
  for (const n of children) {
    const name = sanitize(n.name);
    if (onDisk.has(nameHere(n)) || n.isLocal && !jobs.mayHaveLeft(n))
      continue;
    if (n.kind === "file" && n.remoteVersionId === null)
      continue;
    const common = { id: n.id, name, path: join5(path, name), kind: n.kind, changedMs: n.changedMs, versionId: n.remoteVersionId };
    if (n.kind === "file") {
      away.push({ ...common, sizeBytes: n.sizeBytes, mark: !n.isLocal && markOfFile(n) || { state: "away" } });
      continue;
    }
    const { files, bytes } = sums.get(n.id);
    let mark = markOfFolder(n);
    if (mark?.state !== "coming" && mark?.state !== "noRoom")
      mark = n.isKept ? { state: "coming", files: 0, doneBytes: 0, totalBytes: 0 } : { state: "away" };
    away.push({ ...common, files, sizeBytes: bytes, mark });
  }
  const kept = new Set([...sums.values()].map((s) => s.kept));
  if (node)
    kept.add(node.isKept ? "all" : "none");
  else if (!isRoot)
    kept.add("all");
  else if (!kept.size)
    kept.add(store.keepsNew ? "all" : "none");
  const add = (amounts) => amounts.reduce((sum2, a) => ({ files: sum2.files + a.files, bytes: sum2.bytes + a.bytes }), { files: 0, bytes: 0 });
  const all = [...sums.values()];
  return {
    isInside: true,
    id: parentId,
    path,
    isHere: folder.names !== null,
    kept: kept.size > 1 ? "some" : [...kept][0],
    total: add(all),
    notHere: add(all.map((s) => s.notHere)),
    marks: Object.fromEntries(marks),
    away
  };
}

// src/send.ts
var key2 = (f) => f.id ?? f.path;
var Sender2 = class {
  jobs;
  list = /* @__PURE__ */ new Map();
  lanes;
  refused = 0;
  constructor(jobs, large = LARGE) {
    this.jobs = jobs;
    this.lanes = new Lanes({
      due: () => jobs.turn().then(() => [...this.list.values()].filter((f) => !f.rests)),
      carry: (hand) => this.carry(hand),
      changed: () => jobs.changed()
    }, large);
  }
  add({ id, path, sizeBytes }) {
    const entry = { id, path, sizeBytes, rests: false, isUnderWay: false };
    this.list.set(key2(entry), entry);
    this.ask();
  }
  ask() {
    this.lanes.ask();
  }
  get isRunning() {
    return this.lanes.isRunning;
  }
  done() {
    return this.lanes.done();
  }
  async carry(hand) {
    const { file } = hand;
    if (file.rests || !this.has(file))
      return "done";
    try {
      const up = await this.jobs.announce(file);
      hand.signal.throwIfAborted();
      if (up) {
        this.nowKnownAs(up.id, file);
        const onProgress = (sent) => {
          hand.bytes = sent;
          this.jobs.changed();
        };
        await this.jobs.conclude(up, await this.jobs.send(up, onProgress, hand.signal));
        this.refused = 0;
      }
    } catch (e) {
      if (hand.signal.aborted)
        return "done";
      if (e instanceof DriveUnavailable)
        throw e;
      return this.failed(file, e);
    } finally {
      file.isUnderWay = false;
    }
    this.remove(file);
    return "done";
  }
  async failed(file, e) {
    if (!isUnreachable(e))
      this.refused = 0;
    else if (!await this.jobs.online())
      return "stop";
    else
      this.refused++;
    file.rests = true;
    this.jobs.failed(file, e);
    if (this.refused < 2)
      return "done";
    for (const f of this.list.values())
      f.rests = true;
    return "stop";
  }
  nowKnownAs(id, file) {
    const isListed = this.has(file);
    if (isListed)
      this.list.delete(key2(file));
    Object.assign(file, { id, isUnderWay: true });
    if (isListed && !this.list.has(id))
      this.list.set(id, file);
  }
  remove(file) {
    if (this.has(file))
      this.list.delete(key2(file));
  }
  has(file) {
    return this.list.get(key2(file)) === file;
  }
  forget(id) {
    this.list.delete(id);
    this.lanes.drop((f) => f.id !== id);
  }
  clear() {
    this.list.clear();
    this.lanes.drop(() => false);
  }
  forgetTrouble() {
    for (const f of this.list.values())
      if (f.rests)
        this.list.delete(key2(f));
  }
  get files() {
    return [...this.list.values()];
  }
  get underWay() {
    return this.lanes.hands.filter((h) => h.file.isUnderWay).map((h) => ({ id: h.file.id, doneBytes: h.bytes, totalBytes: h.file.sizeBytes }));
  }
  get toGo() {
    const { files, bytes } = amountOf(this.files.filter((f) => !f.rests));
    return files ? { files, bytes: Math.max(0, bytes - this.lanes.hands.reduce((n, h) => n + h.bytes, 0)) } : null;
  }
  stop() {
    return this.lanes.stop();
  }
};

// src/engine.ts
var SyncEngine = class extends EventEmitter {
  api;
  store;
  layout;
  opts;
  queue = Promise.resolve();
  pullQueued = null;
  waiting = /* @__PURE__ */ new Map();
  fetcher;
  sender;
  leaver;
  items;
  constructor(api, store, layout, opts) {
    super();
    this.api = api;
    this.store = store;
    this.layout = layout;
    this.opts = opts;
    this.items = new Items(store, layout, (id) => this.newFolders.has(id));
    this.fetcher = new Fetcher({
      due: () => this.serial(async () => this.due()),
      pathOf: (id) => this.pathOf(id),
      download: (f, temp, onProgress, signal) => this.api.downloadTo(f.id, temp, onProgress, signal).then((res) => res.versionId, (e) => {
        this.checkpoint();
        throw e;
      }),
      arrive: (f, temp, versionId) => this.serial(() => this.arrive(f, temp, versionId)),
      tempPath: (id) => this.layout.tempPath(this.pathOf(id)),
      discard: (temp) => this.layout.discard(temp),
      hasRoom: (id, bytes) => this.layout.hasRoom(bytes, this.pathOf(id)),
      online: () => this.isOnline(),
      failed: (f, e) => this.downloadFailed(f, e),
      changed: () => {
        this.emit("progress");
        if (!this.fetcher.isRunning)
          this.tellNoRoom();
      }
    }, opts.large);
    this.sender = new Sender2({
      turn: () => this.serial(async () => {
      }),
      announce: async (f) => {
        const stamp2 = await this.stampOf(f);
        return stamp2 && this.sending(() => this.announce(f, stamp2));
      },
      send: (up, onProgress, signal) => this.sendBytes(up, onProgress, signal),
      conclude: (up, refusal) => this.sending(() => this.conclude(up, refusal)),
      online: () => this.isOnline(),
      failed: (f, e) => this.sendFailed(this.placeOf(f), e),
      changed: () => {
        this.emit("progress");
        if (this.putOff.size)
          this.decidePutOff();
      }
    }, opts.large);
    this.leaver = new Lanes({
      due: () => this.serial(() => this.readyToLeave()),
      carry: (hand) => this.leave(hand),
      changed: () => {
        this.emit("progress");
        if (this.leaver.isRunning || !this.hasMadeRoom)
          return;
        this.hasMadeRoom = false;
        if (this.noRoom)
          this.fetcher.ask();
      }
    }, opts.large);
  }
  async isOnline() {
    if (!this.isGreeted)
      return false;
    try {
      await this.api.cursor();
      return true;
    } catch (e) {
      if (isApiError(e) && e.status === 401)
        throw e;
      return false;
    }
  }
  now() {
    return this.opts.now?.() ?? /* @__PURE__ */ new Date();
  }
  note(e) {
    this.emit("event", e);
  }
  serial(fn) {
    const job = async () => {
      this.checkpoint();
      this.foldersSeen.clear();
      this.hasLooked = false;
      this.finishRenaming();
      if (this.store.mayBeGone.size)
        await this.lookForWhatLeft();
      try {
        return await fn();
      } catch (e) {
        this.blameDisk(e, this.layout.root);
        throw e;
      } finally {
        await this.recordFolders();
      }
    };
    const run3 = this.queue.then(job, job);
    this.queue = run3.catch(() => void 0);
    return run3;
  }
  finishRenaming(dir) {
    try {
      this.layout.goBack(dir);
    } catch (e) {
      this.blameDisk(e, dir ?? this.layout.root);
    }
  }
  namesIn(folder, list3) {
    const names = list3(folder);
    if (!names.some(isBetweenNames))
      return names;
    this.finishRenaming(folder);
    return list3(folder);
  }
  sending(fn) {
    return this.serial(async () => {
      try {
        if (!this.offline) {
          await this.greet();
          await this.flushOpsNow();
        }
      } catch (e) {
        if (!isUnreachable(e))
          throw e;
      }
      return fn();
    });
  }
  isAway = false;
  get offline() {
    return this.isAway;
  }
  set offline(isAway) {
    this.isAway = isAway;
    if (isAway)
      this.isGreeted = false;
  }
  halted = false;
  halting = new AbortController();
  checkpoint() {
    if (this.halted)
      throw new DriveUnavailable(`${DRIVE} is being moved.`);
    this.layout.assertThere();
  }
  async halt() {
    this.halted = true;
    this.halting.abort();
    this.pause();
    await Promise.all([this.fetcher.stop(), this.sender.stop(), this.leaver.stop(), this.queue, ...this.copies]);
  }
  pause() {
    this.vanished.clear();
    this.putOff.clear();
    if (this.settleTimer)
      clearTimeout(this.settleTimer);
    this.settleTimer = null;
    this.fetcher.drop(() => false);
    this.sender.clear();
    this.leaver.drop(() => false);
  }
  pathOf(id) {
    return this.layout.pathFor(this.store.path(id));
  }
  isThere(n) {
    return this.chainOf(n).every(([a, path]) => this.isAt(a, path));
  }
  chainOf(n) {
    let path = this.layout.root;
    return this.store.chain(n.id).map((a) => [a, path = join6(path, sanitize(a.name))]);
  }
  isAt(n, path) {
    if (!this.layout.has(path, n.kind))
      return false;
    const ino = this.layout.inode(path);
    if (ino && ino === n.ino)
      return true;
    if (n.kind === "folder" && n.isLocal && n.ownDisk !== this.layout.ownDisk(path) && !isBroken(path))
      return false;
    if (!ino)
      return this.items.isHere(n) ? this.items.has(n, path) : !this.sittingAt(n.parentId, path, n.id);
    if (n.kind === "folder") {
      return !this.foldersByInode(ino).some((o) => o.id !== n.id) && (n.parentId !== null || !n.ino);
    }
    return !this.store.byInode(ino).some((o) => o.id !== n.id && (!n.isLocal || this.shareAPlace(o.id, n.id)));
  }
  shareAPlace(a, b) {
    const [x, y] = [this.pathOf(a), this.pathOf(b)];
    return x === y || this.layout.takesForOne(x, y);
  }
  isGoneHere(n) {
    return this.chainOf(n).some(([a, path]) => a.isLocal && !this.isAt(a, path));
  }
  isGreeted = false;
  async greet() {
    if (this.isGreeted)
      return;
    if (this.store.getMeta("merge") || await this.isAnother())
      await this.mergeNow();
    this.isGreeted = true;
  }
  assertGreeted() {
    if (!this.isGreeted)
      throw new ApiError(503, `${DRIVE} isn't connected right now`);
  }
  async isAnother() {
    const { cursor, lastChange, lastSent } = this.store;
    if (cursor !== null) {
      if (BigInt(await this.api.cursor()) < BigInt(cursor))
        return true;
      if (!lastChange)
        this.store.caughtUp(cursor, await this.lastChangeUpTo(cursor), false);
      else if (!await this.hasInFeed(before(lastChange.seq), lastChange.rootId, (c) => c.seq === lastChange.seq && c.createdAt === lastChange.createdAt, 1))
        return true;
    }
    const line = Object.entries(lastSent?.line ?? {});
    return lastSent !== null && !await this.hasInFeed(cursor ?? "0", lastSent.rootId, (c) => line.every(([key3, value]) => c[key3] === value));
  }
  async hasInFeed(since, rootId, isIt, limit) {
    for (; ; ) {
      const page = await this.changesAfter(since, limit ?? 1e3);
      if (!page || page.changes.some(isIt))
        return true;
      if (!page.roots.includes(rootId) && !page.showsEnds && !await this.api.isAdmin())
        return true;
      if (limit || !page.hasMore)
        return false;
      since = page.cursor;
    }
  }
  async expectInFeed(node) {
    if (this.store.ops().length)
      return;
    const path = new Set(this.store.chain(node.id).map((n) => n.id));
    if (!await this.hasInFeed(this.store.cursor ?? "0", node.rootId, (c) => path.has(c.nodeId)))
      this.doubt();
  }
  doubt() {
    this.store.setMeta("merge", UNSURE);
    this.isGreeted = false;
    this.note({ type: "unsure" });
  }
  async changesAfter(since, limit) {
    try {
      return await this.api.changes(since, limit);
    } catch (e) {
      if (isApiError(e) && e.status === 410)
        return null;
      throw e;
    }
  }
  async lastChangeUpTo(cursor) {
    const last = cursor === "0" ? null : (await this.changesAfter(before(cursor), 1))?.changes[0];
    return last?.seq === cursor ? last : null;
  }
  hasSent = false;
  sent(line, rootId) {
    this.hasSent = true;
    if (rootId)
      this.store.setLastSent({ rootId, line: { deviceId: this.opts.deviceId, ...line } });
  }
  async about(ids, request) {
    try {
      return await request;
    } catch (e) {
      for (const id of isApiError(e) && e.isGone ? ids : []) {
        const node = id && this.store.node(id);
        if (node && !await this.onServer(node.id))
          await this.expectInFeed(node);
      }
      throw e;
    }
  }
  async sendName(id, name) {
    await this.about([id], this.api.patchNode(id, { name }));
    this.sent({ nodeId: id, name }, this.store.node(id)?.rootId);
  }
  async sendMove(id, parentId) {
    await this.about([id, parentId], this.api.patchNode(id, { newParentId: parentId }));
    this.sent({ nodeId: id, parentId }, this.store.node(parentId)?.rootId);
  }
  async sendFolder(parent, name) {
    this.assertGreeted();
    const dto = await this.about([parent?.id], this.api.createFolder(parent?.id ?? null, name));
    this.sent({ nodeId: dto.id }, parent?.rootId ?? dto.id);
    return dto;
  }
  async sendDeletion(id, parentId) {
    await this.about([id], this.api.deleteNode(id));
    this.sent({ nodeId: id, change: "deleted" }, parentId ? this.store.node(parentId)?.rootId : id);
  }
  async mergeNow() {
    const lastThere = this.store.getMeta("merge") === UNSURE ? null : this.store.lastChange;
    if (!this.store.getMeta("merge"))
      this.store.setMeta("merge", "1");
    this.sender.clear();
    for (const op of this.store.ops()) {
      if (op.kind === "delete") {
        await this.sendOp(op).catch((e) => {
          if (!isApiError(e) || isUnreachable(e))
            throw e;
        });
      }
      this.store.removeOp(op.seq);
    }
    this.hasSent = false;
    const cursor = await this.api.cursor();
    const theirs = [];
    const list3 = async (folder, rootId) => {
      for (const dto of await this.api.listNodes(folder)) {
        theirs.push({ dto, rootId: rootId ?? dto.id });
        if (dto.kind === "folder")
          await list3(dto.id, rootId ?? dto.id);
      }
    };
    await list3(null);
    const unsent = /* @__PURE__ */ new Map();
    for (const { dto } of theirs) {
      const mine = this.store.node(dto.id);
      if (mine?.isLocal && mine.kind === "file" && mine.localVersionId !== dto.currentVersionId) {
        const base = await this.baseOfUnsent(mine, lastThere);
        if (base !== void 0)
          unsent.set(mine.id, base);
      }
    }
    const last = await this.lastChangeUpTo(cursor);
    this.checkpoint();
    const here = this.foldersHere();
    const gone = this.store.allNodes().flatMap((folder) => {
      if (folder.kind !== "folder" || !folder.isLocal || this.whereIs(folder))
        return [];
      const isPutBack = this.isPutBack(folder);
      return isPutBack || !here.has(folder.ino) ? [{ folder, isPutBack, inside: this.store.subtree(folder.id) }] : [];
    });
    this.store.transaction(() => {
      const known = new Set(theirs.map((t) => t.dto.id));
      this.store.rememberPins(this.store.allNodes().filter((n) => !known.has(n.id)));
      for (const { dto, rootId } of theirs)
        this.store.applyRemote(dto, rootId);
      for (const n of this.store.allNodes()) {
        if (!known.has(n.id))
          this.store.remove(n.id);
        else if (unsent.has(n.id))
          this.store.setLocal(n.id, { versionId: unsent.get(n.id), isLocal: true, isDirty: true, stamp: n.local });
      }
      for (const { folder, isPutBack, inside: inside2 } of gone) {
        const hasMoved = this.store.node(folder.id)?.parentId !== folder.parentId;
        for (const n of inside2)
          if (this.store.node(n.id) && (this.store.isIn(n.id, folder.id) ? isPutBack && hasMoved : true))
            this.store.setNotHere(n.id);
      }
      this.store.caughtUp(cursor, last, true);
      this.store.setMeta("merge", null);
    });
    this.waiting.clear();
    this.vanished.clear();
    this.renamedElsewhere.clear();
    this.putOff.clear();
    this.elsewhere.clear();
    this.note({ type: "merged" });
  }
  async baseOfUnsent(mine, lastThere) {
    if (mine.localVersionId === null)
      return null;
    const versions = await this.api.listVersions(mine.id).catch((e) => {
      if (isApiError(e) && e.isGone)
        return [];
      throw e;
    });
    const current = versions.find((v) => v.isCurrent);
    const ours = versions.find((v) => v.id === mine.localVersionId && !v.isConflict);
    if (ours && current && ours.versionNo < current.versionNo && await this.api.hasVersion(mine.id, ours.id))
      return void 0;
    const isEarlier = !current || lastThere !== null && Date.parse(current.createdAt) <= Date.parse(lastThere.createdAt);
    return isEarlier ? current?.id ?? null : mine.localVersionId;
  }
  async pull() {
    await this.catchUp();
    await this.atRest();
  }
  async atRest(again = false) {
    if (this.sender.toGo)
      this.sender.ask();
    do {
      if (this.foldersOwed)
        await this.serial(() => this.makeNewFolders());
      if (this.owed || again)
        this.fetcher.ask(again, this.isUrgent);
      if (this.store.marks !== this.askedAt || again)
        this.leaver.ask();
      this.owed = this.isUrgent = again = false;
      this.askedAt = this.store.marks;
      await Promise.all([this.fetcher.done(), this.sender.done(), this.leaver.done()]);
    } while (this.fetcher.isRunning || this.sender.isRunning || this.leaver.isRunning || this.owed || this.foldersOwed || this.store.marks !== this.askedAt);
  }
  goOn() {
    void this.atRest().catch((e) => e instanceof DriveUnavailable || this.note({ type: "error", message: e instanceof Error ? e.message : String(e) }));
  }
  catchUp() {
    if (this.pullQueued)
      return this.pullQueued;
    const queued = this.serial(async () => {
      this.pullQueued = null;
      await this.greet();
      await this.pullNow();
    }).finally(() => {
      if (this.pullQueued === queued)
        this.pullQueued = null;
    });
    return this.pullQueued = queued;
  }
  async pullNow() {
    await this.flushOpsNow();
    let isNew = this.store.cursor === null;
    if (isNew)
      await this.bootstrapNow();
    let applied = 0;
    for (let looks = 0; looks < 4; ) {
      this.hasSent = false;
      const page = await this.changesAfter(this.store.cursor, 200);
      if (!page) {
        if (isNew)
          return;
        isNew = true;
        await this.bootstrapNow();
        continue;
      }
      const gone = /* @__PURE__ */ new Set();
      const deleted = [];
      for (const change of page.changes) {
        await this.apply(change, gone, deleted);
        applied++;
      }
      await this.removeLocally(deleted);
      if (this.isGreeted)
        await this.removeLocally([...gone].filter((id) => this.store.node(id)));
      if (this.isGreeted)
        await this.reconcileRoots(page.roots);
      if (!this.isGreeted)
        return;
      this.store.caughtUp(page.cursor, page.changes.at(-1) ?? this.store.lastChange, !page.hasMore && !this.hasSent);
      if (!page.changes.length)
        break;
      if (!page.hasMore)
        looks++;
    }
    this.note({ type: "pulled", applied });
  }
  async bootstrapNow() {
    this.hasSent = false;
    const cursor = await this.api.cursor();
    const last = await this.lastChangeUpTo(cursor);
    const before2 = this.store.allNodes().map((n) => n.id);
    const seen = /* @__PURE__ */ new Set();
    for (const root of await this.api.listNodes(null))
      await this.takeOver(root, seen);
    for (const id of before2)
      if (!seen.has(id) && this.store.node(id))
        await this.followOrRemove(id);
    if (this.store.mustChoose && this.store.roots().length === 0)
      this.store.keepEverything();
    this.store.caughtUp(cursor, last, !this.hasSent);
    this.note({ type: "bootstrapped", nodes: seen.size });
  }
  async takeOver(dto, seen = /* @__PURE__ */ new Set()) {
    seen.add(dto.id);
    await this.upsert(dto);
    if (dto.kind === "folder")
      for (const child of await this.api.listNodes(dto.id))
        await this.takeOver(child, seen);
  }
  async apply(change, gone, deleted) {
    if (change.change === "deleted") {
      if (!this.store.node(change.nodeId))
        return;
      if (!await this.onServer(change.nodeId))
        return deleted.push(change.nodeId);
    }
    await this.removeLocally(deleted.splice(0));
    const dto = await this.follow(change.nodeId);
    if (!dto)
      gone.add(change.nodeId);
    else if (this.waiting.has(dto.id) && !dto.lease)
      this.goesUp(dto.id, this.pathOf(dto.id));
  }
  async follow(id) {
    const isKnown = this.store.node(id) !== null;
    for (let tries = 1; ; tries++) {
      const dto = await this.onServer(id);
      if (!dto)
        return null;
      try {
        await (isKnown ? this.upsert(dto) : this.takeOver(dto));
        return dto;
      } catch (e) {
        if (!isApiError(e) || !e.isGone || tries === 3)
          throw e;
      }
    }
  }
  async followOrRemove(id) {
    if (!await this.follow(id))
      await this.removeLocally([id]);
  }
  async reconcileRoots(readable) {
    const known = new Set(readable);
    for (const root of this.store.roots()) {
      if (known.has(root.id))
        continue;
      await this.expectInFeed(root);
      if (!this.isGreeted)
        return;
      await this.removeLocally([root.id]);
    }
  }
  placedAnew() {
    this.owed = this.foldersOwed = true;
    this.store.marks++;
  }
  async upsert(dto) {
    this.checkpoint();
    if (dto.parentId && !this.store.node(dto.parentId))
      await this.takeOver(await this.api.getNode(dto.parentId));
    else if (dto.parentId && this.store.isIn(dto.parentId, dto.id)) {
      await this.upsert(await this.api.getNode(dto.parentId));
      return this.upsert(await this.api.getNode(dto.id));
    }
    const rootId = dto.parentId ? this.store.node(dto.parentId).rootId : dto.id;
    const previous = this.store.node(dto.id);
    const name = previous ? await this.followOnDisk(previous, dto.parentId, dto.name) : dto.name;
    const couldFollow = name !== null;
    if (couldFollow)
      dto = { ...dto, name };
    this.store.applyRemote(dto, rootId);
    if (previous && previous.rootId !== rootId)
      this.store.setRoot(dto.id, rootId);
    const current = this.store.node(dto.id);
    if (previous && previous.parentId !== current.parentId)
      this.placedAnew();
    if (current.kind === "folder") {
      if (current.isKept || current.isLocal)
        await this.makeFolder(current.id);
      return;
    }
    if (this.isDirtyOnDisk(current)) {
      this.store.setDirty(current.id, true);
      if (isStale(current))
        this.goesUp(current.id, this.pathOf(current.id));
      return;
    }
    if (!current.remoteVersionId)
      return;
    const folder = this.store.node(current.parentId);
    if (!couldFollow) {
      this.store.setNotHere(current.id);
      current.isLocal = false;
    } else if (current.isLocal && !this.isThere(current) && this.folderNow(folder.id)) {
      if (previous && (previous.name !== dto.name || previous.parentId !== dto.parentId))
        this.renamedElsewhere.add(current.id);
      this.vanished.add(current.id);
      this.settleSoon();
    }
    if (current.isLocal && !isStale(current) || !current.isKept)
      return;
    this.owed = true;
    if (!folder.isLocal)
      this.foldersOwed = true;
  }
  renamedElsewhere = /* @__PURE__ */ new Set();
  async followOnDisk(node, parentId, name) {
    const isElsewhere = () => this.layout.pathFor([...parentId ? this.store.path(parentId) : [], name]) !== this.pathOf(node.id);
    if (parentId && !this.store.node(parentId).isLocal && isElsewhere() && this.whereIs(node))
      await this.makeFolder(parentId);
    const folder = this.folderNow(parentId, true) ?? this.layout.pathFor(parentId ? this.store.path(parentId) : []);
    let to = join6(folder, sanitize(name));
    let at = this.whereIs(node);
    let isDone = true;
    const giveWay = async () => {
      name = (await this.makeWay(parentId, to, node.id, name)).name;
      to = join6(folder, sanitize(name));
    };
    if (at && isElsewhere()) {
      node = await this.noteEdit(node, at);
      try {
        for (at = this.whereIs(node); at && at !== to; at = this.whereIs(node)) {
          if (this.layout.exists(to) && !this.layout.takesForOne(at, to) || this.items.otherAt(parentId, to, node.id))
            await giveWay();
          else if (this.layout.move(at, to))
            break;
          else if (this.layout.exists(at) && !this.layout.exists(to))
            break;
        }
      } catch (e) {
        this.onlyThis(node.id, `\u201C${node.name}\u201D has a new name or place, but can't be moved here`, e);
        isDone = false;
      }
      await this.layout.flush();
    }
    if (!at && node.isLocal && isElsewhere() && this.items.otherAt(parentId, to, node.id))
      await giveWay();
    if (!at && node.isLocal && isElsewhere() && this.isAnotherFile(node, to)) {
      this.layout.changedAt(this.pathOf(node.id));
      await this.layout.flush();
      this.store.setNotHere(node.id);
    }
    if (!at && parentId !== node.parentId) {
      const gone = this.wentWith(node);
      const isGoneToo = gone && parentId && this.store.isIn(parentId, gone.id) && !this.folderNow(parentId);
      if (gone && !isGoneToo)
        this.setNotHere(this.store.subtree(node.id));
    }
    return isDone ? name : null;
  }
  async noteEdit(node, path) {
    if (!this.isDirtyOnDisk(node, path))
      return node;
    await this.layout.flush(path);
    this.isNowFile(node.id, this.layout.stamp(path) ?? node.local, { versionId: node.localVersionId, isDirty: true });
    return this.store.node(node.id);
  }
  isAnotherFile(node, path) {
    const there = node.kind === "file" ? this.layout.stamp(path) : null;
    return there !== null && (!there.ino || there.ino !== node.ino) && this.layout.changed(node.local, there);
  }
  whereIs(node) {
    const folder = this.folderNow(node.parentId);
    const path = folder ? join6(folder, sanitize(node.name)) : this.pathOf(node.id);
    const ino = this.layout.inode(path);
    if (folder && this.isAt(node, path) && (ino && ino === node.ino || !this.sittingAt(node.parentId, path, node.id)))
      return path;
    return node.isLocal && node.ino ? this.nowCalled(dirname5(path), node.ino) : null;
  }
  folderNow(id, orToBe = false) {
    if (id === null)
      return this.layout.root;
    const node = this.store.node(id);
    const dir = this.folderNow(node.parentId, orToBe);
    const path = dir && join6(dir, sanitize(node.name));
    if (path && (orToBe && !node.isLocal || this.isAt(node, path)))
      return path;
    return node.isLocal && node.ino ? this.movedTo(node.ino, dir) : null;
  }
  nowCalled(dir, ino) {
    const name = safeList(dir).find((n) => this.layout.inode(join6(dir, n)) === ino);
    return name ? join6(dir, name) : null;
  }
  foldersSeen = /* @__PURE__ */ new Map();
  hasLooked = false;
  movedTo(ino, dir) {
    const seen = this.foldersSeen.get(ino);
    if (seen && this.layout.inode(seen) === ino)
      return seen;
    const near = dir && this.nowCalled(dir, ino);
    if (near)
      this.foldersSeen.set(ino, near);
    else if (seen || !this.hasLooked) {
      this.foldersSeen = this.foldersHere();
      this.hasLooked = true;
    }
    return this.foldersSeen.get(ino) ?? null;
  }
  wentWith(node) {
    const gone = this.store.chain(node.id).find((a) => a.kind === "folder" && a.isLocal && !this.folderNow(a.id));
    return gone?.id === node.id && !this.isPutBack(gone) ? void 0 : gone;
  }
  isPutBack(folder) {
    return folder.parentId === null || folder.ownDisk !== null || this.layout.ownDisk(this.pathOf(folder.id)) !== null;
  }
  foldersHere(dir = this.layout.root, found2 = /* @__PURE__ */ new Map()) {
    for (const name of safeList(dir, true)) {
      const path = join6(dir, name);
      const ino = this.layout.inode(path);
      if (ino)
        found2.set(ino, path);
      this.foldersHere(path, found2);
    }
    return found2;
  }
  async makeWay(parentId, path, id, name = this.store.node(id).name) {
    const sitting = this.sittingAt(parentId, path, id);
    const other = sitting ?? this.items.otherAt(parentId, path, id);
    const there = other && await this.onServer(other.id);
    if (other && there?.name === other.name && there.parentId === other.parentId) {
      const theirs = await this.api.listNodes(parentId);
      const free = this.items.freeName(parentId, dirname5(path), name, theirs.filter((c) => c.id !== id).map((c) => c.name), id);
      if (free !== name && theirs.find((c) => c.id === id)?.name === name) {
        await this.sendName(id, free).catch((e) => {
          if (!isApiError(e) || !e.isGone)
            throw e;
        });
      }
      return { aside: path, name: free };
    }
    const aside = this.items.freePath(parentId, dirname5(path), sitting?.name ?? this.layout.otherName(path) ?? basename5(path));
    if (sitting)
      await this.noteEdit(sitting, path);
    if (this.layout.move(path, aside)) {
      await this.layout.flush();
      if (sitting)
        this.store.renameLocal(sitting.id, basename5(aside));
    }
    if (other && !sitting)
      this.store.renameLocal(other.id, this.items.freeName(parentId, dirname5(path), other.name));
    return { aside, name };
  }
  async makeWayFor(id, path) {
    const { parentId, name: was } = this.store.node(id);
    const { aside, name } = await this.makeWay(parentId, path, id);
    if (name !== was)
      this.store.renameLocal(id, name);
    return aside;
  }
  async onServer(id) {
    try {
      return await this.api.getNode(id);
    } catch (e) {
      if (isApiError(e) && e.isGone)
        return null;
      throw e;
    }
  }
  isOthers(node, path) {
    const ino = this.layout.inode(path);
    if (ino && ino === node.ino)
      return false;
    return this.sittingAt(node.parentId, path, node.id) !== null || [...this.store.byInode(ino), ...this.foldersByInode(ino)].some((o) => o.id !== node.id);
  }
  isOnlyAnothers(node, path = this.pathOf(node.id)) {
    return !this.items.isHere(node) && this.layout.exists(path) && this.isOthers(node, path);
  }
  sittingAt(parentId, path, id) {
    if (!this.layout.exists(path))
      return null;
    return this.items.named(parentId, path).find((c) => c.id !== id && this.items.isHere(c) && this.isAt(c, join6(dirname5(path), sanitize(c.name)))) ?? null;
  }
  newFolders = /* @__PURE__ */ new Map();
  newInodes = /* @__PURE__ */ new Map();
  isNow(id, folder) {
    const before2 = this.newInodes.get(folder.ino);
    if (before2 !== void 0 && before2 !== id)
      this.newFolders.delete(before2);
    if (folder.ino)
      this.newInodes.set(folder.ino, id);
    this.newFolders.set(id, folder);
  }
  isNowFile(id, stamp2, as) {
    this.store.transaction(() => {
      for (const o of this.store.byInode(stamp2?.ino ?? 0)) {
        if (o.id !== id && (this.shareAPlace(o.id, id) || !this.isThere(o)))
          this.store.forgetInode(o.id);
      }
      this.store.setLocal(id, { ...as, isLocal: true, stamp: stamp2 });
    });
    this.renamedElsewhere.delete(id);
  }
  foldersByInode(ino) {
    const id = this.newInodes.get(ino) ?? "";
    const seen = this.newFolders.get(id)?.ino === ino ? this.store.node(id) : null;
    return seen ? [seen] : this.store.foldersByInode(ino);
  }
  async makeFolder(id) {
    const node = this.store.node(id);
    if (node.parentId && !node.isLocal && !this.store.node(node.parentId).isLocal)
      await this.makeFolder(node.parentId);
    let path = this.folderNow(id, true);
    if (!path)
      return;
    if (node.isLocal)
      return this.sawFolder(node, path);
    if (this.layout.isLink(path) && !this.layout.isFolder(path))
      return;
    while (this.layout.exists(path) && (!this.layout.isFolder(path) || this.isOthers(node, path)) || this.items.otherAt(node.parentId, path, id)) {
      await this.makeWayFor(id, path);
      path = join6(dirname5(path), sanitize(this.store.node(id).name));
    }
    const isOurs2 = !this.layout.exists(path);
    try {
      if (!this.layout.mkdir(path))
        return;
      if (!isOurs2)
        this.writeName(node, path);
      this.sawFolder(node, path, isOurs2);
    } catch (e) {
      this.onlyThis(id, `Couldn't make the folder \u201C${node.name}\u201D`, e);
    }
  }
  writeName(node, path) {
    try {
      this.layout.writeAs(path);
    } catch (e) {
      this.onlyThis(node.id, `\u201C${basename5(path)}\u201D is written in other letters here, and that can't be changed`, e);
    }
  }
  sawFolder(node, path, isOurs2 = this.newFolders.get(node.id)?.isOurs ?? false) {
    const [ino, ownDisk2] = [this.layout.inode(path), this.layout.ownDisk(path)];
    if (!ino && !this.layout.isFolder(path))
      return;
    if (ino)
      this.foldersSeen.set(ino, path);
    if (node.isLocal && node.ino === ino && node.ownDisk === ownDisk2)
      return;
    this.layout.changedAt(path);
    this.isNow(node.id, { ino, ownDisk: ownDisk2, isOurs: isOurs2 });
  }
  async recordFolders() {
    if (!this.newFolders.size)
      return;
    await this.layout.flush();
    const needed = this.store.neededFolders();
    this.store.transaction(() => {
      for (const [id, { ino, ownDisk: ownDisk2, isOurs: isOurs2 }] of this.newFolders) {
        const node = this.store.node(id);
        if (!node || !ino && !this.layout.isFolder(this.pathOf(id)))
          continue;
        this.store.setFolderHere(id, ino, ownDisk2);
        if ((isOurs2 || needed.has(id)) && node.leaves === null)
          this.store.setLeaving(id, 0);
      }
    });
    this.newFolders.clear();
    this.newInodes.clear();
  }
  async makeNewFolders() {
    this.foldersOwed = false;
    for (const n of this.store.foldersNeverHere())
      await this.makeFolder(n.id);
  }
  owed = true;
  foldersOwed = false;
  first = /* @__PURE__ */ new Set();
  isUrgent = false;
  askedAt = -1;
  toldNoRoom = false;
  tellNoRoom() {
    const waiting = this.noRoom;
    if (waiting && !this.toldNoRoom)
      this.note({ type: "noRoom", ...waiting });
    this.toldNoRoom = waiting !== null;
  }
  get downloading() {
    return this.fetcher.coming;
  }
  get noRoom() {
    return this.fetcher.noRoom;
  }
  get isLettingGo() {
    return this.leaver.isRunning;
  }
  due() {
    if (!this.isGreeted)
      return [];
    const files = this.store.notHere().filter((n) => this.isDue(n));
    const folders = new Map([...new Set(files.map((n) => n.parentId))].map((id) => [id, this.pathOf(id)]));
    for (const [id, dir] of folders)
      if (!this.takesFiles(id, dir))
        folders.delete(id);
    if (this.first.size) {
      const ids = new Set(files.map((n) => n.id));
      for (const id of this.first)
        if (!ids.has(id))
          this.first.delete(id);
    }
    return files.filter((n) => folders.has(n.parentId)).map((n) => ({ id: n.id, name: n.name, path: `${folders.get(n.parentId)}/${n.name}`, sizeBytes: n.sizeBytes, versionId: n.remoteVersionId, isFirst: this.first.has(n.id) }));
  }
  takesFiles(id, dir) {
    if (!this.layout.isFolder(dir))
      return false;
    if (this.layout.canWriteIn(dir))
      return true;
    this.report(id, `Nothing new comes into \u201C${this.store.node(id).name}\u201D, because nobody may write in that folder`);
    return false;
  }
  isDue(n) {
    if (n.kind !== "file" || n.remoteVersionId === null)
      return false;
    if (!n.isLocal)
      return n.isKept;
    return isStale(n) && n.leaves === null && !this.isDirtyOnDisk(n) && this.isThere(n);
  }
  async arrive(f, temp, versionId) {
    if (!this.isGreeted)
      return false;
    const node = this.store.node(f.id);
    if (!node || !this.isDue(node))
      return false;
    if (versionId !== node.remoteVersionId) {
      if (node.remoteVersionId !== f.versionId)
        return false;
      this.store.setRemoteVersion(f.id, versionId);
    }
    if (this.isGoneHere(this.store.node(node.parentId)))
      return false;
    if (node.localVersionId && !await this.api.hasVersion(node.id, node.localVersionId)) {
      await this.explainMissing(node);
      return false;
    }
    return this.place(node, temp, versionId);
  }
  async explainMissing(node) {
    if (!await this.onServer(node.id))
      await this.expectInFeed(node);
    else
      this.doubt();
  }
  async downloadFailed(f, e) {
    if (isApiError(e) && e.isGone) {
      return this.serial(async () => {
        const node = this.store.node(f.id);
        if (node && this.isGreeted)
          await this.expectInFeed(node);
      }).catch((err) => {
        if (!isUnreachable(err))
          throw err;
      });
    }
    this.blameDisk(e, this.pathOf(f.id));
    this.report(f.id, `Couldn't download \u201C${f.name}\u201D: ${e instanceof Error ? e.message : String(e)}. It will be tried again.`);
  }
  reported = /* @__PURE__ */ new Set();
  report(item, message) {
    if (this.reported.has(item))
      return;
    this.reported.add(item);
    this.note({ type: "error", message });
  }
  blameDisk(e, path) {
    const { code, path: at = path } = e ?? {};
    if (code === "EIO")
      this.hasErrors(at);
  }
  hasErrors(path) {
    const disk = this.layout.diskName(path);
    if (this.reported.has(`disk ${disk}`) || !isPluggedIn(path))
      return;
    this.reported.add(`disk ${disk}`);
    this.note({ type: "breaking", path, disk });
  }
  async hides(folder) {
    const isSo = await hidesFiles(folder);
    if (isSo)
      this.hasErrors(folder);
    return isSo;
  }
  lists = /* @__PURE__ */ new Map();
  hiding = /* @__PURE__ */ new Map();
  async mayBeThere(path) {
    if (this.layout.exists(path))
      return false;
    const folder = dirname5(path);
    if (!this.lists.has(folder)) {
      const names = this.namesIn(folder, safeList);
      this.lists.set(folder, { names: new Set(names), isUnsure: names.some((n) => isBetweenNames(n) || n.endsWith(".") && !this.layout.exists(join6(folder, n))) });
    }
    const list3 = this.lists.get(folder);
    if (list3.isUnsure || list3.names.has(basename5(path)))
      return true;
    const { dev } = statSync3(folder);
    if (!this.hiding.has(dev))
      this.hiding.set(dev, await this.hides(folder));
    return this.hiding.get(dev);
  }
  onlyThis(id, message, e) {
    this.checkpoint();
    const code = e.code ?? "";
    const isInTheWay = code === "EROFS" && this.layout.canWriteIn(this.layout.root);
    if (!isInTheWay && !["EACCES", "EPERM", "EBUSY", "EINVAL", "ENAMETOOLONG"].includes(code))
      throw e;
    this.report(id, `${message}: ${e.message}`);
  }
  skip(path, reason) {
    if (this.reported.has(path))
      return;
    this.reported.add(path);
    this.note({ type: "skipped", path, reason });
  }
  isDirtyOnDisk(n, path = this.pathOf(n.id)) {
    if (n.kind !== "file" || !n.isLocal)
      return false;
    const now = this.layout.stamp(path);
    if (!now)
      return false;
    return n.isDirty || this.layout.changed(n.local, now);
  }
  async place(node, temp, versionId) {
    if (!this.store.node(node.parentId).isLocal)
      await this.makeFolder(node.parentId);
    let dest = this.pathOf(node.id);
    let mine = null;
    let same = false;
    const belongsToAnother = () => this.items.otherAt(node.parentId, dest, node.id) !== null;
    while (!same && !mine && (this.layout.exists(dest) || belongsToAnother())) {
      const there = this.layout.stamp(dest);
      if (!there || this.isOthers(node, dest) || belongsToAnother()) {
        await this.makeWayFor(node.id, dest);
        node = this.store.node(node.id);
        dest = this.pathOf(node.id);
      } else if (node.isLocal)
        break;
      else if (await this.layout.sameBytes(temp, dest))
        same = !this.layout.changed(there, this.layout.stamp(dest));
      else
        mine = this.stepAside(node, dest);
    }
    if (!same && !this.layout.place(temp, dest, node.local))
      return false;
    if (same)
      this.writeName(node, dest);
    const stamp2 = this.layout.stamp(dest);
    await this.layout.flush(dest);
    this.isNowFile(node.id, stamp2, { versionId, isDirty: false });
    this.reported.delete(node.id);
    this.note({ type: "downloaded", path: dest });
    if (!mine)
      return true;
    this.note({ type: "conflict", path: dest, copy: mine });
    try {
      await this.handleLocalNow(mine);
    } catch (e) {
      if (e instanceof DriveUnavailable)
        throw e;
    }
    return true;
  }
  stepAside(node, path) {
    const copy = this.copyBeside(node, path);
    return this.layout.move(path, copy) ? copy : null;
  }
  copyBeside(node, path) {
    return this.items.freePath(node.parentId, dirname5(path), conflictCopyName(node.name, this.opts.deviceName, this.now()));
  }
  async readyToLeave() {
    if (!this.isGreeted)
      return [];
    const yesterday = this.layout.now() - DAY;
    for (const n of this.store.foldersMadeHere())
      if (this.isThere(n) && this.layout.since(this.pathOf(n.id)) <= yesterday)
        this.store.setLeaving(n.id, 0);
    const ready = [];
    for (const n of this.store.leaving()) {
      await this.breathe();
      if (n.kind === "folder")
        await this.letFoldersGo(n.id);
      const now = n.kind === "file" && this.isThere(n) && this.layout.stamp(this.pathOf(n.id));
      if (!now)
        continue;
      if (!this.layout.hasDate(now, n.leaves))
        this.store.pin(n.id, "keepDownloaded");
      else if (n.localVersionId && !this.isDirtyOnDisk(n))
        ready.push(n);
    }
    return ready;
  }
  async leave({ file, signal }) {
    try {
      const isInDrive = await this.api.holds(file.id, file.localVersionId, signal).catch((e) => {
        if (isApiError(e) && e.isGone)
          return null;
        throw e;
      });
      await this.serial(async () => {
        const n = this.store.node(file.id);
        if (!this.isGreeted || !n || n.leaves !== file.leaves || n.localVersionId !== file.localVersionId || !this.isThere(n) || this.isDirtyOnDisk(n))
          return;
        if (isInDrive === null)
          await this.explainMissing(n);
        else if (isInDrive)
          await this.takeOff(n);
        else
          this.sendAgain(n);
      });
    } catch (e) {
      if (signal.aborted)
        return "done";
      if (e instanceof DriveUnavailable)
        throw e;
      if (!await this.isOnline())
        return "stop";
      this.report(file.id, `\u201C${file.name}\u201D can't leave this computer yet: ${e instanceof Error ? e.message : String(e)}. It will be tried again.`);
    }
    return "done";
  }
  async takeOff(n) {
    this.opts.beforeLeaving?.();
    if (!this.layout.remove(this.pathOf(n.id), n.local))
      return;
    this.store.mayBeGone.set(n.id, n.leaves);
    await this.layout.flush();
    this.store.setNotHere(n.id);
    this.hasMadeRoom = true;
    await this.letFoldersGo(n.parentId);
  }
  hasMadeRoom = false;
  async letFoldersGo(id) {
    const node = id && this.store.node(id);
    if (!node || node.leaves === null || !node.isLocal || !this.isThere(node) || !this.layout.isEmpty(this.pathOf(node.id)))
      return;
    if (this.store.neededFolders().has(node.id))
      return;
    if (await this.hides(this.pathOf(node.id)))
      return;
    this.opts.beforeLeaving?.();
    if (!this.layout.removeDirIfEmpty(this.pathOf(node.id)))
      return;
    this.store.mayBeGone.set(node.id, node.leaves);
    await this.layout.flush();
    this.store.setNotHere(node.id);
    await this.letFoldersGo(node.parentId);
  }
  sendAgain(n) {
    if (this.sentAgain.has(n.id) || isStale(n))
      return this.report(n.id, `\u201C${n.name}\u201D stays on this computer, because ${DRIVE} has lost a part of it`);
    this.sentAgain.add(n.id);
    this.store.setDirty(n.id, true);
    this.goesUp(n.id, this.pathOf(n.id));
  }
  sentAgain = /* @__PURE__ */ new Set();
  async lookForWhatLeft() {
    for (const [id, mark] of this.store.mayBeGone) {
      await this.breathe();
      const n = this.store.node(id);
      if (n && !this.isThere(n))
        continue;
      const now = n?.kind === "file" && !n.isDirty && n.localVersionId && this.layout.stamp(this.pathOf(id));
      if (now && !(now.ino && now.ino === n.ino) && !this.layout.hasDate(now, mark)) {
        this.store.setNotHere(id);
        this.toCompare(this.store.node(id));
      }
      this.store.isSeen(id);
    }
  }
  staysHere(id, path) {
    const node = this.store.node(id);
    if (!node.isKept && node.leaves === null && !this.goesToo(node, path))
      this.store.pin(id, "keepDownloaded");
  }
  goesToo(node, path) {
    const folder = node.parentId ? this.store.node(node.parentId) : null;
    if (!folder?.leaves || this.layout.since(path) > folder.leaves)
      return false;
    this.store.setLeaving(node.id, node.kind === "file" ? this.layout.stamp(path)?.mtimeMs ?? 0 : folder.leaves);
    return true;
  }
  async removeLocally(ids, here) {
    if (!ids.length)
      return;
    this.layout.assertThere();
    const went = [];
    for (const id of ids)
      if (await this.isRemoved(id, here))
        went.push(id);
    await this.layout.flush();
    for (const id of went)
      this.forget(id);
    this.store.marks++;
  }
  async isRemoved(id, here) {
    const places = /* @__PURE__ */ new Map();
    const goes = /* @__PURE__ */ new Map();
    for (const n of this.store.subtree(id)) {
      const dir = n.id === id ? this.folderNow(n.parentId) : places.get(n.parentId);
      const path = dir && join6(dir, sanitize(n.name));
      if (!path || !this.isAt(n, path))
        continue;
      places.set(n.id, path);
      const as = here ? here.saw.get(n.id) : n.isLocal && !this.isDirtyOnDisk(n, path) && n.local;
      if (n.kind === "folder")
        goes.set(path, null);
      else if (as)
        goes.set(path, as);
    }
    let isStuck = false;
    const go = async (n) => {
      const path = places.get(n.id);
      if (!path)
        return;
      const as = goes.get(path);
      try {
        await this.breathe();
        const to = await this.layout.throwAway(path, here?.isWhole && n.id === id ? void 0 : goes);
        if (to) {
          here?.trashed.push({ path, to });
          return this.note({ type: "removed", path });
        }
        if (n.kind === "folder") {
          for (const child of this.store.children(n.id))
            await go(child);
          return void this.layout.removeDirIfEmpty(path);
        }
        if (as)
          here?.keep(n, path);
        if (as && this.layout.remove(path, as))
          return this.note({ type: "removed", path });
        if (here || !n.isLocal)
          return;
        const beside = this.items.freePath(n.parentId, dirname5(path), preservedName(n.name, this.now()));
        if (this.layout.move(path, beside))
          this.note({ type: "preserved", path: beside, was: n.name });
      } catch (e) {
        this.onlyThis(n.id, `\u201C${n.name}\u201D was deleted, but not here`, e);
        isStuck = true;
      }
    };
    const item = this.store.node(id);
    if (item)
      await go(item);
    return !isStuck;
  }
  forget(id) {
    for (const n of this.store.subtree(id)) {
      this.waiting.delete(n.id);
      this.sender.forget(n.id);
    }
    this.store.removeSubtree(id);
  }
  get uploading() {
    return this.sender.underWay.flatMap(({ id, doneBytes, totalBytes }) => {
      const path = this.pathOf(id);
      return this.store.node(id) ? [{ path, name: basename5(path), sentBytes: doneBytes, totalBytes }] : [];
    });
  }
  get toSend() {
    return this.sender.toGo;
  }
  goesUp(id, path) {
    const stamp2 = this.layout.stamp(path);
    if (stamp2)
      this.sender.add({ id, path, sizeBytes: stamp2.size });
  }
  placeOf(f) {
    return f.id ? this.pathOf(f.id) : f.path;
  }
  async stampOf(f) {
    const stamp2 = await this.layout.restingStamp(this.placeOf(f));
    return stamp2?.size === f.sizeBytes ? stamp2 : null;
  }
  async announce(f, stamp2) {
    this.assertGreeted();
    const path = this.placeOf(f);
    const node = f.id ? this.store.node(f.id) : null;
    const comps = relative3(this.layout.root, path).split(sep4);
    const parent = f.id ? this.store.node(node?.parentId ?? "") : this.items.atPath(comps.slice(0, -1));
    if (!parent || !this.isThere(node ?? parent) || !f.id && this.items.at(parent.id, path)) {
      if (!f.id)
        await this.handleLocalNow(path).finally(() => this.settleSoon());
      return null;
    }
    if (this.layout.changed(stamp2, this.layout.stamp(path)))
      return null;
    if (node && !this.hasNews(node)) {
      this.waiting.delete(node.id);
      return null;
    }
    try {
      const half = node && await this.unfinished(node, stamp2);
      if (half && !node.isLocal)
        this.staysHere(node.id, path);
      const upload = half ?? await this.begin(parent, node?.name ?? basename5(path), path, node, stamp2);
      return { id: upload.nodeId, stamp: stamp2, upload, isComplete: half?.isComplete ?? false };
    } catch (e) {
      await this.refused(node?.id ?? null, parent.id, path, stamp2, e);
      return null;
    }
  }
  hasNews(n) {
    return n.isLocal ? this.isDirtyOnDisk(n) : n.remoteVersionId === null;
  }
  async sendBytes(up, onProgress, signal) {
    if (up.isComplete)
      return null;
    const path = this.pathOf(up.id);
    const still = () => !this.layout.changed(up.stamp, this.layout.stamp(this.pathOf(up.id)));
    try {
      await this.api.sendChunks(path, up.upload, (read2) => !this.layout.changed(up.stamp, this.layout.stampFrom(read2, path)) && still(), onProgress, signal);
      return null;
    } catch (e) {
      this.checkpoint();
      if (e instanceof FileChanged || e.code === "ENOENT" || !still())
        return new FileChanged(path);
      if (!isApiError(e) || isUnreachable(e))
        throw e;
      return e;
    }
  }
  async conclude({ id, stamp: stamp2, upload, isComplete }, refusal) {
    this.assertGreeted();
    const node = this.store.node(id);
    if (!node?.parentId || this.store.halfUpload(id)?.representationId !== upload.representationId)
      return;
    const path = this.pathOf(id);
    if (!this.isThere(node) || this.layout.changed(stamp2, this.layout.stamp(path)))
      return;
    if (refusal instanceof FileChanged) {
      if (refusal.path !== path)
        this.goesUp(id, path);
      return;
    }
    try {
      if (refusal)
        throw refusal;
      let current = { id: upload.versionId, sizeBytes: stamp2.size };
      if (isComplete)
        current = await this.currentIfTaken(upload);
      else {
        await this.api.finalizeUpload(upload.representationId);
        this.sent({ nodeId: id, versionId: upload.versionId }, node.rootId);
      }
      this.store.transaction(() => {
        this.store.setCurrent(id, current.id, current.sizeBytes);
        this.isNowFile(id, stamp2, { versionId: upload.versionId, isDirty: false });
        this.store.clearHalfUpload(id);
      });
      if (current.id !== upload.versionId)
        this.owed = true;
      if (node.leaves !== null)
        this.leaver.ask();
      this.waiting.delete(id);
      this.reported.delete(path);
      this.note({ type: node.localVersionId ? "uploaded" : "created", path });
    } catch (e) {
      await this.refused(id, node.parentId, path, stamp2, e);
    }
  }
  async refused(id, parentId, path, stamp2, e) {
    this.checkpoint();
    if (!this.layout.stamp(path))
      return;
    if (!isApiError(e) || isUnreachable(e))
      throw e;
    if (e.isLeased) {
      if (!id)
        return;
      const holder = e.holder?.deviceName ?? "another device";
      this.store.setDirty(id, true);
      if (!this.waiting.has(id))
        this.note({ type: "waiting", path, holder });
      this.waiting.set(id, { path, holder });
      return;
    }
    if (id)
      this.store.clearHalfUpload(id);
    if (e.isGone && !await this.onServer(id ?? parentId))
      return this.expectInFeed(this.store.node(id ?? parentId));
    if (!e.isStaleBase)
      throw e;
    await this.stale(id, path, stamp2, e);
  }
  sendFailed(path, e) {
    this.blameDisk(e, path);
    this.report(path, `Couldn't send \u201C${basename5(path)}\u201D: ${e instanceof Error ? e.message : String(e)}. It will be tried again.`);
  }
  async sendNow(f, what) {
    const written = this.layout.stamp(f.path);
    const send = async (f2) => {
      const stamp2 = await this.stampOf(f2);
      const up = stamp2 && await this.announce(f2, stamp2);
      if (up)
        await this.conclude(up, await this.sendBytes(up, () => {
        }, this.halting.signal));
    };
    try {
      await send(f);
      const copy = this.sender.files.find((c) => !c.id && c.path !== f.path && !this.layout.changed(written, this.layout.stamp(c.path)));
      if (copy)
        await send(copy);
    } catch (e) {
      if (!isUnreachable(e))
        throw e;
      this.sender.add(f);
      this.note({ type: "queued", what });
    }
  }
  async begin(parent, name, path, node, stamp2) {
    accessSync2(path, constants2.R_OK);
    await this.layout.flush(path);
    const base = node?.localVersionId ?? null;
    const up = await this.api.beginUpload(parent.id, name, stamp2.size, base, stamp2.mtimeMs);
    const isNew = !this.store.node(up.nodeId);
    if (isNew)
      this.sent({ nodeId: up.nodeId, deviceId: void 0 }, parent.rootId);
    this.store.transaction(() => {
      if (node && node.id !== up.nodeId)
        this.store.setNotHere(node.id);
      if (isNew) {
        this.store.applyRemote({ id: up.nodeId, parentId: parent.id, kind: "file", name, sizeBytes: 0, currentVersionId: null, lease: null }, parent.rootId);
      }
      this.isNowFile(up.nodeId, stamp2, { versionId: base, isDirty: true });
      this.staysHere(up.nodeId, path);
      this.store.setHalfUpload({ nodeId: up.nodeId, representationId: up.representationId, stamp: stamp2 });
    });
    if (isNew)
      this.emit("listed");
    if (node && node.id !== up.nodeId)
      await this.expectInFeed(node);
    return up;
  }
  async unfinished(node, stamp2) {
    const half = this.store.halfUpload(node.id);
    if (!half)
      return null;
    if (!this.layout.changed(half.stamp, stamp2)) {
      try {
        return await this.api.uploadState(half.representationId);
      } catch (e) {
        if (!isApiError(e) || !e.isGone)
          throw e;
      }
    }
    this.store.clearHalfUpload(node.id);
    return null;
  }
  async currentIfTaken(up) {
    const versions = await this.api.listVersions(up.nodeId);
    const current = versions.find((v) => v.isCurrent) ?? null;
    if (current && (current.id === up.versionId || versions.some((v) => v.baseVersionId === up.versionId)))
      return current;
    const mine = versions.find((v) => v.id === up.versionId);
    throw new ApiError(409, "stale base", "stale_base", { current, ...mine?.isConflict && { conflictVersionId: mine.id } });
  }
  async stale(id, path, stamp2, e) {
    const theirs = e.currentVersion;
    if (id && theirs?.nodeId !== id)
      return this.expectInFeed(this.store.node(id));
    if (!theirs)
      return;
    if (!id) {
      if (!await this.follow(theirs.nodeId))
        return;
      if (this.layout.changed(stamp2, this.layout.stamp(path)))
        return;
    }
    if (theirs.sizeBytes === stamp2.size) {
      this.store.setNotHere(theirs.nodeId);
      this.toCompare(this.store.node(theirs.nodeId));
      return;
    }
    await this.keepBoth(this.store.node(theirs.nodeId), path, stamp2, e.conflictVersionId);
  }
  toCompare(node) {
    if (!node.isKept)
      this.store.pin(node.id, "keepDownloaded");
    this.owed = true;
  }
  async keepBoth(original, path, stamp2, uploadedVersionId) {
    this.store.setNotHere(original.id);
    this.owed = true;
    const copy = this.layout.stamp(path) && this.stepAside(original, path);
    if (copy) {
      await this.layout.flush();
      this.note({ type: "conflict", path, copy });
      if (uploadedVersionId && !this.layout.changed(stamp2, this.layout.stamp(copy))) {
        const dto = await this.api.detach(uploadedVersionId, basename5(copy));
        this.sent({ nodeId: dto.id }, original.rootId);
        this.store.transaction(() => {
          this.store.applyRemote(dto, original.rootId);
          this.isNowFile(dto.id, stamp2, { versionId: dto.currentVersionId, isDirty: false });
          this.staysHere(dto.id, copy);
        });
      } else
        this.goesUp(null, copy);
    }
    await this.follow(original.id);
  }
  async ensureFolder(components) {
    let parent = null;
    let path = this.layout.root;
    for (const comp of components) {
      path = join6(path, comp);
      let next = this.items.at(parent?.id ?? null, path);
      if (next && next.kind !== "folder")
        throw new Error(`${comp} is a file on the server`);
      const moved = !next && this.layout.isFolder(path) ? this.movedFolder(path) : null;
      if (moved && await this.adoptMove(moved, relative3(this.layout.root, path).split(sep4))) {
        next = this.store.node(moved.id);
        path = this.pathOf(next.id);
        this.sawFolder(next, path);
      }
      if (!next) {
        const [ino, ownDisk2] = [this.layout.inode(path), this.layout.ownDisk(path)];
        let dto;
        let isNew = true;
        try {
          dto = await this.sendFolder(parent, comp);
        } catch (e) {
          if (!(isApiError(e) && e.status === 409))
            throw e;
          const found2 = (await this.api.listNodes(parent?.id ?? null)).find((c) => c.name === comp && c.kind === "folder");
          if (!found2)
            throw e;
          [dto, isNew] = [found2, false];
        }
        this.store.transaction(() => {
          this.store.applyRemote(dto, parent?.rootId ?? dto.id);
          if (isNew)
            this.staysHere(dto.id, this.pathOf(dto.id));
        });
        next = this.store.node(dto.id);
        if (ino)
          this.isNow(next.id, { ino, ownDisk: ownDisk2, isOurs: false });
        await this.makeFolder(next.id);
      }
      parent = next;
    }
    return parent;
  }
  async handleLocal(absPath) {
    if (this.store.cursor === null)
      return;
    await this.sending(() => this.handleLocalNow(absPath)).finally(() => this.settleSoon());
    await this.atRest();
  }
  vanished = /* @__PURE__ */ new Set();
  settleTimer = null;
  settleSoon() {
    if (!this.vanished.size || this.settleTimer)
      return;
    this.settleTimer = setTimeout(() => {
      this.settleTimer = null;
      void this.serial(() => this.settleVanished()).then(() => this.atRest()).catch((e) => e instanceof DriveUnavailable || this.note({ type: "error", message: `outside changes: ${e instanceof Error ? e.message : String(e)}` }));
    }, this.opts.settleMs ?? 1500);
    this.settleTimer.unref?.();
  }
  putOff = /* @__PURE__ */ new Map();
  mayBeOnItsWay(node) {
    const sizes = new Set(this.store.subtree(node.id).flatMap((n) => n.isLocal && n.local?.size || []));
    const files = this.sender.files.filter((f) => sizes.has(f.sizeBytes) && this.layout.stamp(this.placeOf(f))?.size === f.sizeBytes);
    if (files.length)
      this.putOff.set(node.id, files);
    return files.length > 0;
  }
  decidePutOff() {
    for (const [id, files] of this.putOff) {
      while (files.length && !this.sender.has(files[files.length - 1]))
        files.pop();
      if (files.length)
        continue;
      this.putOff.delete(id);
      this.vanished.add(id);
    }
    this.settleSoon();
  }
  movedFile(path) {
    const now = this.layout.stamp(path);
    return this.store.byInode(now?.ino ?? 0).find((n) => n.local?.size === now?.size && !this.isThere(n)) ?? null;
  }
  movedFolder(absDir) {
    const disk = this.layout.ownDisk(absDir);
    if (disk)
      return this.store.ownDisks().find((n) => n.ownDisk === disk && !this.isThere(n)) ?? null;
    const isTop = dirname5(absDir) === this.layout.root;
    const moved = this.foldersByInode(this.layout.inode(absDir)).filter((n) => !this.isThere(n));
    if (moved.length)
      return moved.find((n) => n.parentId === null === isTop) ?? moved[0];
    let budget = 300;
    const search = (dir, depth) => {
      let names;
      try {
        names = readdirSync3(dir);
      } catch {
        return null;
      }
      const dirs = [];
      for (const name of names) {
        if (budget-- <= 0)
          return null;
        if (name.startsWith("."))
          continue;
        try {
          const st = lstatSync4(join6(dir, name));
          if (st.isDirectory())
            dirs.push(join6(dir, name));
          else if (st.isFile()) {
            const node = this.movedFile(join6(dir, name));
            if (node)
              return { node, depth };
          }
        } catch {
        }
      }
      for (const d of dirs) {
        const found2 = search(d, depth + 1);
        if (found2)
          return found2;
      }
      return null;
    };
    const hit = search(absDir, 1);
    if (!hit)
      return null;
    let folder = hit.node;
    for (let i = 0; i < hit.depth && folder; i++)
      folder = folder.parentId ? this.store.node(folder.parentId) : null;
    if (!folder || folder.kind !== "folder" || this.isThere(folder))
      return null;
    return folder;
  }
  elsewhere = /* @__PURE__ */ new Set();
  isElsewhere(node) {
    return node !== null && (this.elsewhere.has(node.id) || this.isElsewhere(node.parentId ? this.store.node(node.parentId) : null));
  }
  async adoptMove(node, comps) {
    const toTop = comps.length === 1;
    if (toTop !== (node.parentId === null))
      return false;
    const name = comps[comps.length - 1];
    const parent = toTop ? null : await this.ensureFolder(comps.slice(0, -1));
    if (parent && (parent.id === node.id || this.store.subtree(node.id).some((n) => n.id === parent.id)))
      return false;
    const was = this.store.path(node.id).join("/");
    const moves = parent !== null && parent.id !== node.parentId;
    const recorded = sanitize(node.name);
    const path = this.layout.pathFor(comps);
    const isHowItIsWritten = writesSo(recorded, name) && this.layout.takesForOne(join6(dirname5(path), recorded), path);
    const renames = recorded !== name && !isHowItIsWritten;
    if (!moves && !renames)
      return true;
    this.elsewhere.add(node.id);
    await this.layout.flush(path);
    let sent;
    let otherName = false;
    try {
      sent = await this.orQueue(async () => {
        try {
          if (moves)
            await this.sendMove(node.id, parent.id);
          if (renames)
            await this.sendName(node.id, name);
        } catch (e) {
          if (!isApiError(e) || e.status !== 409)
            throw e;
          await this.putOnServer(node.id, parent?.id ?? null, name);
          otherName = true;
        }
      });
    } catch (e) {
      if (!isApiError(e) || !e.isGone)
        throw e;
      this.elsewhere.delete(node.id);
      return false;
    }
    const stays = node.isKept || (node.kind === "file" ? node.leaves !== null : !!node.leaves);
    this.store.transaction(() => {
      if (moves) {
        this.store.reparentLocal(node.id, parent.id, parent.rootId);
        const now = this.store.node(node.id);
        if (stays && !now.isKept && !this.goesToo(now, path))
          this.store.pin(node.id, "keepDownloaded");
      }
      if (renames)
        this.store.renameLocal(node.id, name);
      if (!sent && moves)
        this.store.addOp({ kind: "move", nodeId: node.id, arg: parent.id });
      if (!sent && renames)
        this.store.addOp({ kind: "rename", nodeId: node.id, arg: name });
    });
    if (otherName)
      await this.upsert(await this.api.getNode(node.id));
    this.elsewhere.delete(node.id);
    this.vanished.delete(node.id);
    this.placedAnew();
    this.note({ type: "outside", what: `\u201C${was}\u201D is now \u201C${comps.join("/")}\u201D` });
    return true;
  }
  async putOnServer(id, parentId, name) {
    const namesIn2 = async (folder) => new Set((await this.api.listNodes(folder)).filter((c) => c.id !== id).map((c) => c.name));
    const now = await this.api.getNode(id);
    const there = await namesIn2(parentId);
    const free = uniqueName(name, there);
    if (parentId && now.parentId !== parentId) {
      if (there.has(now.name))
        now.name = uniqueName(free, /* @__PURE__ */ new Set([...there, ...await namesIn2(now.parentId)]));
      await this.sendName(id, now.name);
      await this.sendMove(id, parentId);
    }
    if (now.name !== free)
      await this.sendName(id, free);
  }
  async settleVanished() {
    if (!this.vanished.size)
      return;
    if (!this.layout.available || !this.layout.exists(this.layout.root)) {
      this.vanished.clear();
      return;
    }
    await this.visitUntracked();
    const isUpToDate = await this.orQueue(() => this.pullNow());
    await this.recordFolders();
    const depth = new Map([...this.vanished].map((id) => [id, this.store.chain(id).length]));
    const byDepth = [...depth.keys()].sort((a, b) => depth.get(a) - depth.get(b));
    this.vanished.clear();
    for (const id of byDepth)
      this.layout.changedAt(this.pathOf(id));
    await this.layout.flush();
    const taken = /* @__PURE__ */ new Map();
    for (const id of byDepth)
      if (this.layout.exists(this.pathOf(id)))
        taken.set(this.layout.inode(this.pathOf(id)), this.pathOf(id));
    this.lists.clear();
    this.hiding.clear();
    const order = (id) => {
      const node = this.store.node(id);
      return node?.ino && taken.has(node.ino) ? 2 : node && this.layout.exists(this.pathOf(id)) ? 0 : 1;
    };
    for (const id of byDepth.map((id2) => ({ id: id2, at: order(id2) })).sort((a, b) => a.at - b.at).map((o) => o.id)) {
      try {
        await this.settleOne(id, taken, isUpToDate);
      } catch (e) {
        this.checkpoint();
        if (isUnreachable(e))
          throw e;
        this.report(id, `\u201C${this.store.node(id)?.name}\u201D isn't here any more, and that couldn't be sent: ${e instanceof Error ? e.message : String(e)}. It will be tried again.`);
      }
    }
    await this.makeNewFolders();
  }
  async settleOne(id, taken, isUpToDate) {
    let node = this.store.node(id);
    if (!node)
      return;
    let path = this.pathOf(id);
    const wasRenamed = this.renamedElsewhere.delete(id);
    if (this.isThere(node) || this.isElsewhere(node))
      return;
    const at = taken.get(node.ino);
    if (node.ino && at && this.layout.inode(at) === node.ino) {
      await this.handleEach([at]);
      if (this.isThere(this.store.node(id)) || await this.adoptMove(node, relative3(this.layout.root, at).split(sep4)))
        return;
      if (node.parentId)
        return;
    }
    if (node.isLocal && this.mayHaveLeft(node)) {
      this.setNotHere(this.store.subtree(id));
      if (this.layout.exists(path))
        await this.handleEach([path]);
      return;
    }
    const { parentId } = node;
    const isItself = () => (parentId === null || this.isThere(this.store.node(parentId))) && this.store.chain(id).every((n) => n.isLocal);
    if (isItself() && await this.mayBeThere(path)) {
      if (wasRenamed)
        this.renamedElsewhere.add(id);
      return;
    }
    const wasOnOtherDisk = node.ownDisk !== null;
    const isOnOtherDisk = node.kind === "folder" && node.isLocal && this.layout.ownDisk(path) !== null;
    if (parentId === null || wasOnOtherDisk || isOnOtherDisk) {
      const there = this.layout.exists(path) && this.isOthers(node, path) ? await this.makeWayFor(id, path) : path;
      node = this.store.node(id);
      path = this.pathOf(id);
      await this.bringBack(node);
      if (!this.belongsHere(node)) {
      } else if (isOnOtherDisk)
        this.note({ type: "outside", what: `\u201C${node.name}\u201D is on another disk now. What isn't there yet comes from ${DRIVE}` });
      else if (wasOnOtherDisk)
        this.note({ type: "outside", what: `\u201C${node.name}\u201D isn't on another disk any more. It comes from ${DRIVE} again. To delete it, use ${WINDOW}` });
      else if (node.isLocal) {
        const what = `The location \u201C${node.name}\u201D was removed from the folder and has been put back. To delete a location, use ${WINDOW}`;
        this.note({ type: "outside", what, back: { path, why: "location" } });
      }
      await this.handleEach([there]);
      return;
    }
    const isMissing = isItself();
    if (isMissing)
      this.checkpoint();
    if (this.isThere(node))
      return;
    if (!isMissing || this.mayBeOnItsWay(node)) {
      if (wasRenamed)
        this.renamedElsewhere.add(id);
      return;
    }
    let gone;
    try {
      gone = !wasRenamed && await this.deleteWhatWasHere(node, isUpToDate);
    } catch (e) {
      this.checkpoint();
      if (!isApiError(e) || isUnreachable(e))
        throw e;
      await this.bringBack(node);
      this.report(id, `\u201C${node.name}\u201D can't be deleted: ${e.message}. It comes back.`);
      return;
    }
    if (!gone && node.kind === "file") {
      await this.bringBack(node);
      const what = `\u201C${node.name}\u201D was deleted here, but another device had changed it meanwhile. That version is kept and comes back`;
      this.note({ type: "outside", what, back: { path, why: "changed" } });
      return;
    }
    if (gone)
      this.note({ type: "outside", what: `\u201C${node.name}\u201D was deleted on this computer, so it is deleted on every device` });
    else {
      this.store.transaction(() => {
        this.store.choose(id, "onlineOnly");
        this.setNotHere(this.store.subtree(id));
      });
      this.note({ type: "outside", what: `\u201C${node.name}\u201D was deleted here. What this computer didn't have of it stays in ${DRIVE}, and doesn't come here any more` });
    }
    this.store.marks++;
    if (this.layout.exists(path))
      await this.handleEach([path]);
  }
  mayHaveLeft(n) {
    if (n.leaves === null && !this.store.mayBeGone.has(n.id))
      return false;
    return n.kind === "file" ? n.localVersionId !== null : this.store.children(n.id).every((c) => !c.isLocal || this.mayHaveLeft(c));
  }
  belongsHere(n, needed = this.store.neededFolders()) {
    return n.isKept || needed.has(n.id);
  }
  async deleteWhatWasHere(node, isUpToDate) {
    if (this.store.subtree(node.id).some((n) => !n.isLocal || isStale(n) || this.mayHaveLeft(n))) {
      for (const child of this.store.children(node.id))
        await this.deleteWhatWasHere(child, isUpToDate);
      return false;
    }
    await this.deleteOnServer(node, isUpToDate);
    this.forget(node.id);
    return true;
  }
  async deleteOnServer(node, isUpToDate, known = this.versionsIn(node.id)) {
    let went = [node.id];
    const send = async () => {
      const isAsKnown = Object.entries(this.versionsIn(node.id)).every(([id, version]) => known[id] === version);
      if (isAsKnown)
        await this.sendDeletion(node.id, node.parentId);
      else
        went = await this.deleteAsKnown(node.id, known);
    };
    try {
      if (isUpToDate && await this.orQueue(send))
        return went;
    } catch (e) {
      if (!isApiError(e) || !e.isGone || await this.onServer(node.id))
        throw e;
      return went;
    }
    const ofThis = Object.keys(this.versionsIn(node.id)).filter((id) => id in known);
    this.store.addOp({ kind: "delete", nodeId: node.id, arg: JSON.stringify(Object.fromEntries(ofThis.map((id) => [id, known[id]]))) });
    return null;
  }
  versionsIn(id) {
    return Object.fromEntries(this.store.subtree(id).map((n) => [n.id, n.remoteVersionId]));
  }
  async deleteAsKnown(id, known) {
    const mayGo = async (dto2) => {
      const some = [];
      let whole = dto2.id in known && known[dto2.id] === dto2.currentVersionId;
      if (dto2.kind === "folder") {
        for (const child of await this.api.listNodes(dto2.id)) {
          const inside2 = await mayGo(child);
          some.push(...inside2);
          if (inside2[0] !== child)
            whole = false;
        }
      }
      return whole ? [dto2] : some;
    };
    const dto = await this.api.getNode(id);
    const goes = await mayGo(dto);
    for (const g of goes) {
      await this.sendDeletion(g.id, g.parentId).catch(async (e) => {
        if (g === dto || !isApiError(e) || !e.isGone || await this.onServer(g.id))
          throw e;
      });
    }
    if (goes[0] !== dto) {
      const isFile = dto.kind === "file";
      const what = isFile ? "it was changed meanwhile. That version is kept" : "something in it was changed meanwhile. That is kept";
      const back = this.store.node(id) && { path: this.pathOf(id), why: isFile ? "changed" : "inIt" };
      this.note({ type: "outside", what: `\u201C${dto.name}\u201D was deleted here, but ${what}`, back: back ?? void 0 });
    }
    return goes.map((g) => g.id);
  }
  setNotHere(nodes) {
    this.store.transaction(() => nodes.forEach((n) => this.store.setNotHere(n.id)));
  }
  async bringBack(node) {
    const missing = this.store.subtree(node.id).filter((n) => !this.isThere(n));
    const copies = /* @__PURE__ */ new Map();
    const folders = /* @__PURE__ */ new Set();
    for (const n of missing) {
      const path = this.pathOf(n.id);
      const now = this.layout.stamp(path);
      if (this.isOthers(n, path))
        continue;
      if (n.kind === "folder" && this.layout.isFolder(path))
        folders.add(n.id);
      else if (n.isLocal && n.local && now && !this.layout.changed({ ...n.local, ino: 0 }, now))
        copies.set(n.id, now);
      else
        continue;
      this.layout.changedAt(path);
      if (now)
        await certain(path);
    }
    await this.layout.flush();
    this.store.transaction(() => {
      for (const n of missing) {
        const path = this.pathOf(n.id);
        const stamp2 = copies.get(n.id);
        if (stamp2)
          this.isNowFile(n.id, stamp2, { versionId: n.localVersionId, isDirty: n.isDirty });
        else
          this.store.setNotHere(n.id);
        if (folders.has(n.id))
          this.store.setFolderHere(n.id, this.layout.inode(path), this.layout.ownDisk(path));
      }
    });
    const needed = this.store.neededFolders();
    for (const n of missing)
      if (n.kind === "folder" && this.belongsHere(n, needed))
        await this.makeFolder(n.id);
    this.owed = true;
  }
  async noteMissing() {
    this.putOff.clear();
    const needed = this.store.neededFolders();
    const inside2 = /* @__PURE__ */ new Map();
    for (const n of this.store.allNodes()) {
      const siblings = inside2.get(n.parentId);
      if (siblings)
        siblings.push(n);
      else
        inside2.set(n.parentId, [n]);
    }
    const look3 = async (folder, dir, isThere) => {
      for (const n of inside2.get(folder) ?? []) {
        await this.breathe();
        const path = join6(dir, sanitize(n.name));
        const itIs = isThere && this.isAt(n, path);
        if (!itIs && (n.isLocal || !n.parentId && this.belongsHere(n, needed)))
          this.vanished.add(n.id);
        await look3(n.id, path, itIs);
      }
    };
    await look3(null, this.layout.root, true);
  }
  breathed = 0;
  async breathe() {
    if (performance.now() - this.breathed < 20)
      return;
    await new Promise((r) => setImmediate(r));
    this.breathed = performance.now();
  }
  async handleLocalNow(absPath) {
    const rel = relative3(this.layout.root, absPath);
    if (!rel || rel.startsWith("..") || isAbsolute3(rel))
      return;
    const given = rel.split(sep4);
    if (isIgnored(given))
      return;
    this.checkpoint();
    const items = this.items.to(given);
    const comps = this.items.onRecord(given, items);
    absPath = join6(this.layout.root, ...comps);
    const node = items[comps.length - 1] ?? null;
    let st;
    try {
      st = lstatSync4(absPath);
    } catch (e) {
      if (!isGone(absPath))
        throw e;
      const isFolderKnown = items.length >= comps.length - 1;
      const gone = node ? [node] : isFolderKnown ? this.items.missingAs(items[comps.length - 2]?.id ?? null, absPath) : [];
      for (const n of gone)
        if (n.isLocal)
          this.vanished.add(n.id);
      const why = node ? null : this.whyNeverSynced(absPath);
      if (why)
        this.skip(absPath, why);
      return;
    }
    const isFolder = st.isDirectory() || st.isSymbolicLink() && this.layout.isFolder(absPath) && (node ?? this.movedFolder(absPath))?.kind === "folder";
    if (st.isSymbolicLink() && !isFolder) {
      if (isBroken(absPath))
        statSync3(absPath);
      this.skip(absPath, NEVER.link);
      return;
    }
    const known = items.find((n, i) => !this.isAt(n, join6(this.layout.root, ...comps.slice(0, i + 1))));
    if (known?.isLocal) {
      this.vanished.add(known.id);
      return;
    }
    if (known)
      return this.handleLocalNow(await this.makeWayFor(known.id, this.pathOf(known.id)));
    if (node?.isLocal && given[given.length - 1] !== comps[comps.length - 1]) {
      const called = this.layout.otherName(absPath);
      if (called && await this.adoptMove(node, [...comps.slice(0, -1), called]))
        return this.handleLocalNow(this.pathOf(node.id));
    }
    if (isFolder) {
      const folder = node ?? await this.ensureFolder(comps);
      const path = this.pathOf(folder.id);
      if (!folder.isLocal) {
        if (folder.leaves === null)
          this.goesToo(folder, path);
        this.writeName(folder, path);
      }
      this.sawFolder(folder, path);
      await this.handleEach(this.listed(path));
      return;
    }
    if (!st.isFile())
      return;
    if (node) {
      if (node.isLocal && !this.isDirtyOnDisk(node))
        return;
      if (!node.isLocal && node.remoteVersionId) {
        this.toCompare(node);
        return;
      }
      this.store.setDirty(node.id, true);
      this.goesUp(node.id, absPath);
      return;
    }
    if (comps.length === 1) {
      this.skip(absPath, NEVER.loose);
      return;
    }
    const moved = this.movedFile(absPath);
    if (moved && await this.adoptMove(moved, comps)) {
      const now = this.store.node(moved.id);
      if (this.isDirtyOnDisk(now)) {
        this.store.setDirty(now.id, true);
        this.goesUp(now.id, absPath);
      }
      return;
    }
    await this.ensureFolder(comps.slice(0, -1));
    this.goesUp(null, absPath);
  }
  async scanAll() {
    if (this.store.cursor === null)
      return;
    await this.sending(async () => {
      await this.visitUntracked();
      this.checkpoint();
      if (this.layout.exists(this.layout.root))
        await this.noteMissing();
      await this.settleVanished();
      await this.makeNewFolders();
    });
    await this.atRest(true);
    if (!this.vanished.size)
      return;
    await this.sending(() => this.settleVanished());
    await this.atRest();
  }
  async visitUntracked() {
    this.elsewhere.clear();
    this.sender.forgetTrouble();
    await this.handleEach(this.listed(this.layout.root));
  }
  listed(folder) {
    try {
      return this.namesIn(folder, (dir) => readdirSync3(dir)).map((name) => join6(folder, name));
    } catch (e) {
      if (!isGone(folder))
        this.sendFailed(folder, e);
      return [];
    }
  }
  async handleEach(paths2) {
    for (const path of paths2) {
      await this.breathe();
      try {
        await this.handleLocalNow(path);
      } catch (e) {
        this.checkpoint();
        if (isUnreachable(e))
          throw e;
        this.sendFailed(path, e);
      }
    }
  }
  async retryWaiting() {
    for (const id of this.waiting.keys())
      this.goesUp(id, this.pathOf(id));
    await this.atRest();
  }
  list(parentId) {
    const views = this.store.children(parentId).map((n) => this.view(n));
    return views.sort((a, b) => a.kind === b.kind ? a.name.localeCompare(b.name, void 0, { numeric: true }) : a.kind === "folder" ? -1 : 1);
  }
  item(id) {
    const n = this.store.node(id);
    return n ? this.view(n) : null;
  }
  ancestry(id) {
    const chain = [];
    let cur = this.store.node(id);
    while (cur) {
      chain.unshift(this.view(cur));
      cur = cur.parentId ? this.store.node(cur.parentId) : null;
    }
    return chain;
  }
  view(n) {
    const path = this.pathOf(n.id);
    let modifiedMs = null;
    try {
      if (!this.isOnlyAnothers(n, path))
        modifiedMs = statSync3(path).mtimeMs;
    } catch {
      modifiedMs = null;
    }
    let state = "synced";
    if (!n.isKept && !n.isLocal)
      state = "away";
    else if (n.kind === "file") {
      if (this.waiting.has(n.id))
        state = "waiting";
      else if (!n.isLocal || !this.isThere(n))
        state = "missing";
      else if (this.isDirtyOnDisk(n))
        state = "edited";
    }
    return { id: n.id, parentId: n.parentId, kind: n.kind, name: n.name, sizeBytes: n.sizeBytes, path, state, isKept: n.isKept, leaseHolder: n.leaseHolder, modifiedMs, changedMs: n.changedMs, versionId: n.remoteVersionId };
  }
  async keep(ids, isWanted) {
    const asked = this.layout.now();
    const answer = await this.serial(async () => {
      this.assertKnown(ids);
      const items = ids.flatMap((id) => this.store.subtree(id));
      const marks = isWanted ? [] : await this.marksFor(items, asked);
      this.store.transaction(() => {
        for (const id of ids)
          this.store.choose(id, isWanted ? "keepDownloaded" : "onlineOnly");
        for (const [id, mark] of marks)
          this.store.setLeaving(id, mark);
      });
      if (isWanted) {
        for (const n of items)
          if (n.kind === "file" && (!n.isLocal || isStale(n)))
            this.first.add(n.id);
      }
      this.isUrgent ||= isWanted;
      return this.afterChoice(ids);
    });
    this.goOn();
    return answer;
  }
  async keepWhatIsHere(ids) {
    const answer = await this.serial(async () => {
      this.assertKnown(ids);
      const isWhole = (n, parts) => {
        const inside2 = this.store.children(n.id);
        const whole = inside2.filter((c) => isWhole(c, parts));
        if (n.isLocal && whole.length === inside2.length)
          return true;
        parts.push(...whole.map((c) => c.id));
        return false;
      };
      this.store.transaction(() => {
        for (const id of ids) {
          const parts = [];
          if (isWhole(this.store.node(id), parts))
            continue;
          this.store.choose(id, "onlineOnly");
          for (const part of parts)
            this.store.pin(part, "keepDownloaded");
        }
      });
      return this.afterChoice(ids);
    });
    this.goOn();
    return answer;
  }
  async choose({ everything = false, keep, keepsNew }) {
    const asked = this.layout.now();
    const answer = await this.serial(async () => {
      this.assertKnown(keep ?? []);
      const roots = this.store.roots().map((n) => n.id);
      const kept = new Set((keep ?? []).flatMap((id) => this.store.subtree(id).map((n) => n.id)));
      const others = everything || !keep ? [] : roots.flatMap((id) => this.store.subtree(id)).filter((n) => !kept.has(n.id));
      const marks = await this.marksFor(others, asked);
      this.store.transaction(() => {
        if (everything)
          this.store.keepEverything();
        else if (keep)
          this.store.keepOnly(keep);
        for (const [id, mark] of marks)
          this.store.setLeaving(id, mark);
        if (keepsNew !== void 0)
          this.store.setKeepsNew(keepsNew);
      });
      return this.afterChoice(roots);
    });
    this.goOn();
    return answer;
  }
  toChooseFrom(parentId) {
    const sums = this.sumsOf(parentId);
    const received = /* @__PURE__ */ new Map();
    for (const [id, bytes] of this.fetcher.underWay) {
      if (this.store.node(id)?.isLocal)
        continue;
      for (const n of this.store.chain(id))
        received.set(n.id, (received.get(n.id) ?? 0) + bytes);
    }
    return {
      mustChoose: this.store.mustChoose,
      isListed: this.store.cursor !== null,
      keepsNew: this.store.keepsNew,
      room: this.layout.room,
      items: this.list(parentId).map(({ id, name, kind, path, isKept }) => {
        const { files, bytes, bytesHere, bytesKept, kept } = sums.get(id);
        return { id, name, kind, files, bytes, bytesHere: bytesHere + (received.get(id) ?? 0), bytesKept, kept, isKept, disk: this.layout.otherDisk(path) };
      })
    };
  }
  cover(folderId) {
    const file = this.store.newestIn(folderId, PICTURED, 2e4);
    return file && this.view(file);
  }
  sumsOf(parentId) {
    const state = `${this.store.writes} ${this.fetcher.runs}`;
    if (this.sums.state !== state || this.sums.of.size === 20)
      this.sums = { state, of: /* @__PURE__ */ new Map() };
    let sums = this.sums.of.get(parentId);
    if (!sums)
      this.sums.of.set(parentId, sums = this.store.sums(parentId, this.fetcher.left));
    return sums;
  }
  sums = { state: "", of: /* @__PURE__ */ new Map() };
  look({ path, id }) {
    this.layout.assertThere();
    if (id && !this.store.node(id))
      return null;
    const asked = id ? this.pathOf(id) : resolve3(path ?? this.layout.root);
    const comps = this.layout.inRoot(asked) ?? this.layout.inRoot(realPath(asked));
    if (!comps)
      return { isInside: false };
    const isRoot = !comps.length;
    const known = this.items.to(comps);
    const node = id ? this.store.node(id) : known[comps.length - 1] ?? null;
    const there = join6(this.layout.root, ...this.items.onRecord(comps, known));
    const names = this.layout.isFolder(there) ? safeList(there).filter((name) => !isViewSetting(name) && !(isRoot && name === MARKER_DIR)) : null;
    if (node ? node.kind === "file" : !isRoot && !names)
      return null;
    let why = null;
    for (let n = comps.length; !node && !why && n > known.length; n--)
      why = this.whyNeverSynced(join6(this.layout.root, ...comps.slice(0, n)));
    const parentId = node?.id ?? null;
    const recorded = new Set(node || isRoot ? this.store.diskNames(parentId) : names);
    const called = new Map((names ?? []).filter((name) => !recorded.has(name)).map((name) => [this.items.at(parentId, join6(there, name))?.id ?? "", name]));
    return look(this.store, {
      sending: this.sender.underWay,
      newFiles: this.sender.files.flatMap((f) => f.id ? [] : [f.path]),
      coming: this.fetcher.underWay,
      noRoom: this.fetcher.left,
      waiting: this.waiting
    }, { node, isRoot, path: asked, realPath: there, names, called }, {
      sums: (parentId2) => this.sumsOf(parentId2),
      whyNever: (path2) => why ?? this.whyNeverSynced(path2),
      isFolder: (path2) => this.layout.isFolder(path2),
      mayHaveLeft: (n) => this.mayHaveLeft(n)
    });
  }
  assertKnown(ids) {
    if (!ids.every((id) => this.store.node(id)))
      throw new Error("That item is gone.");
  }
  async afterChoice(ids) {
    this.owed = this.foldersOwed = true;
    this.fetcher.drop((id) => {
      const n = this.store.node(id);
      return n !== null && this.isDue(n);
    });
    this.leaver.drop((f) => this.store.node(f.id)?.leaves === f.leaves);
    return { leaving: this.store.toLeave, stays: await this.neverSynced(ids) };
  }
  async marksFor(items, asked) {
    const marks = [];
    const paths2 = /* @__PURE__ */ new Map();
    for (const n of items) {
      await this.breathe();
      const dir = paths2.get(n.parentId ?? "");
      const path = dir ? join6(dir, sanitize(n.name)) : this.pathOf(n.id);
      paths2.set(n.id, path);
      if (n.isLocal)
        marks.push([n.id, n.kind === "folder" ? asked : (this.layout.stamp(path) ?? n.local)?.mtimeMs ?? 0]);
    }
    return marks;
  }
  async neverSynced(ids) {
    const found2 = [];
    const look3 = async (folder, dir) => {
      const inside2 = new Map(this.store.children(folder.id).map((n) => [sanitize(n.name), n]));
      for (const name of safeList(dir)) {
        if (found2.length >= 100)
          return;
        await this.breathe();
        const path = join6(dir, name);
        const node = inside2.get(name) ?? this.items.at(folder.id, path);
        if (node?.isLocal) {
          if (node.kind === "folder" && node.leaves !== null)
            await look3(node, path);
          continue;
        }
        const reason = this.whyNeverSynced(path);
        if (reason && !isViewSetting(name))
          found2.push({ path, reason });
      }
    };
    for (const id of ids) {
      const node = this.store.node(id);
      if (node.kind === "folder" && node.leaves !== null && this.isThere(node))
        await look3(node, this.pathOf(id));
    }
    return found2;
  }
  whyNeverSynced(path) {
    const comps = relative3(this.layout.root, path).split(sep4);
    if (isIgnored(comps))
      return NEVER.temporary;
    try {
      const st = lstatSync4(path);
      if (st.isSymbolicLink())
        return NEVER.link;
      if (st.isFile())
        return comps.length === 1 ? NEVER.loose : null;
      return st.isDirectory() ? null : NEVER.special;
    } catch {
      if (!isGone(path))
        return null;
      if (path.includes("\uFFFD"))
        return NEVER.name;
      return path.endsWith(".") && safeList(dirname5(path)).includes(basename5(path)) ? NEVER.dot : null;
    }
  }
  createFolder(parentId, rawName) {
    return this.sending(async () => {
      const name = rawName.trim();
      if (!name || name.includes("/") || name === "." || name === "..")
        throw new Error("That name can't be used for a folder.");
      const parent = parentId ? this.store.node(parentId) : null;
      if (parentId && (!parent || parent.kind !== "folder"))
        throw new Error("That folder is gone.");
      const dto = await this.sendFolder(parent, this.items.freeName(parentId, parent ? this.pathOf(parent.id) : this.layout.root, name));
      this.store.transaction(() => {
        this.store.applyRemote(dto, parent?.rootId ?? dto.id);
        if (!this.store.node(dto.id).isKept)
          this.store.pin(dto.id, "keepDownloaded");
      });
      await this.makeFolder(dto.id);
      return this.view(this.store.node(dto.id));
    });
  }
  rename(id, rawName) {
    return this.sending(async () => {
      const node = this.store.node(id);
      if (!node)
        throw new Error("That item is gone.");
      const name = rawName.trim();
      if (!name || name.includes("/") || name === "." || name === "..")
        throw new Error("That name can't be used.");
      if (name !== node.name) {
        const there = node.isLocal || node.isKept ? this.sittingAt(node.parentId, join6(dirname5(this.pathOf(id)), sanitize(name)), id) : null;
        if (there && there.name !== name)
          throw new ApiError(409, `\u201C${there.name}\u201D is already here, and this disk can't tell the two names apart.`);
        const sent = await this.orQueue(() => this.sendName(id, name));
        if (sent)
          await this.upsert(await this.api.getNode(id));
        else {
          if (this.store.children(node.parentId).some((c) => c.id !== id && c.name === name))
            throw new ApiError(409, `\u201C${name}\u201D is already here.`);
          const itsName = await this.followOnDisk(node, node.parentId, name) ?? name;
          this.store.transaction(() => {
            this.store.renameLocal(id, itsName);
            this.store.addOp({ kind: "rename", nodeId: id, arg: itsName });
          });
          this.note({ type: "queued", what: `Renamed to \u201C${itsName}\u201D here` });
        }
      }
      return this.view(this.store.node(id));
    });
  }
  move(ids, newParentId) {
    return this.sending(async () => {
      const target = this.store.node(newParentId);
      if (!target || target.kind !== "folder")
        throw new Error("That folder is gone.");
      for (const id of ids) {
        const node = this.store.node(id);
        if (!node || node.parentId === newParentId)
          continue;
        if (id === newParentId || this.store.subtree(id).some((n) => n.id === newParentId))
          throw new Error(`\u201C${node.name}\u201D can't go inside itself.`);
        const sent = await this.orQueue(() => this.sendMove(id, newParentId));
        if (sent) {
          await this.upsert(await this.api.getNode(id));
          continue;
        }
        const free = this.items.freeName(newParentId, this.folderNow(newParentId, true) ?? this.pathOf(newParentId), node.name);
        const name = await this.followOnDisk(node, newParentId, free) ?? free;
        this.store.transaction(() => {
          if (name !== node.name) {
            this.store.renameLocal(id, name);
            this.store.addOp({ kind: "rename", nodeId: id, arg: name });
          }
          this.store.reparentLocal(id, newParentId, target.rootId);
          this.store.addOp({ kind: "move", nodeId: id, arg: newParentId });
        });
        this.placedAnew();
        this.note({ type: "queued", what: `Moved \u201C${name}\u201D here` });
      }
    });
  }
  throwAway(paths2) {
    const asked = [...new Set(paths2)].map((path) => {
      const comps = this.namesTo(path);
      const at = join6(this.layout.root, ...comps ?? []);
      return { path, comps, at, saw: this.layout.stamp(at) };
    });
    return this.serial(async () => {
      const { trashed, stays } = { trashed: [], stays: [] };
      const items = [];
      for (const { path, comps, at, saw } of asked) {
        await this.breathe();
        this.checkpoint();
        const item = comps && this.items.atPath(comps);
        const reason = () => {
          if (!comps)
            return "notInside";
          if (!comps.length || comps[0] === MARKER_DIR)
            return "own";
          if (isGone(at))
            return "gone";
          if (comps.length === 1 && item)
            return "location";
          return saw && this.layout.changed(saw, this.layout.stamp(at)) ? "changed" : null;
        };
        let why = reason();
        const to = why ? null : await this.layout.throwAway(at, saw ? /* @__PURE__ */ new Map([[at, saw]]) : void 0);
        if (to) {
          trashed.push({ path, to });
          if (item?.isLocal)
            items.push(item);
          continue;
        }
        why ??= reason() ?? "noTrash";
        stays.push({ path, why, reason: STAYS[why] });
      }
      await this.layout.flush();
      if (this.store.cursor !== null) {
        for (const n of items)
          if (!this.isThere(n))
            this.vanished.add(n.id);
      }
      this.settleSoon();
      for (const { path } of trashed)
        this.note({ type: "removed", path });
      return { trashed, stays };
    });
  }
  delete(ids, { isWhole = false, seen } = {}) {
    const isSomethingThere = (n) => this.layout.exists(this.pathOf(n.id)) && !this.isOnlyAnothers(n);
    const isAsSeen = (n) => n.remoteVersionId === seen[n.id] && (n.isLocal ? !this.isDirtyOnDisk(n) : !isSomethingThere(n));
    const saw = /* @__PURE__ */ new Map();
    const onItsWay = /* @__PURE__ */ new Set();
    const known = {};
    for (const n of ids.flatMap((id) => this.store.subtree(id))) {
      known[n.id] = n.remoteVersionId;
      const stamp2 = this.isOnlyAnothers(n) ? null : this.layout.stamp(this.pathOf(n.id));
      if (stamp2)
        saw.set(n.id, stamp2);
      else if (!n.isLocal)
        onItsWay.add(n.id);
    }
    return this.sending(async () => {
      const isUpToDate = await this.orQueue(() => this.pullNow());
      const dir = this.opts.deletedDir && join6(this.opts.deletedDir, this.now().toISOString().replace(/[:.]/g, "-"));
      let keptAt = null;
      const keep = (n, path) => {
        const to = dir && join6(dir, ...this.store.path(n.id).map(sanitize));
        if (!to || this.layout.exists(to))
          return;
        this.layout.copy(path, to);
        keptAt = dir;
      };
      const gone = [];
      const trashed = [];
      try {
        for (const id of ids) {
          const node = this.store.node(id);
          if (!node || seen && !isAsSeen(node))
            continue;
          for (const n of this.store.subtree(id)) {
            if (isWhole && n.isLocal && n.localVersionId === n.remoteVersionId)
              known[n.id] = n.remoteVersionId;
            if (onItsWay.has(n.id) && n.local && n.localVersionId === known[n.id])
              saw.set(n.id, n.local);
            const as = saw.get(n.id);
            if (!as)
              continue;
            if (n.local && n.localVersionId === n.remoteVersionId && !this.layout.changed(as, n.local))
              known[n.id] = n.remoteVersionId;
            const from = this.pathOf(n.id);
            if (!this.layout.hasTrash(from) && !this.layout.changed(as, this.layout.stamp(from)))
              keep(n, from);
          }
          const went = await this.deleteOnServer(node, isUpToDate, known);
          if (!went)
            this.note({ type: "queued", what: `Deleted \u201C${node.name}\u201D here` });
          gone.push(...went ?? [id]);
        }
      } finally {
        await this.removeLocally(gone, { saw, isWhole, keep, trashed });
      }
      return { keptAt, trashed, stays: ids.filter((id) => this.store.node(id)) };
    });
  }
  deleteEmptied(id) {
    return this.sending(async () => {
      const isUpToDate = await this.orQueue(() => this.pullNow());
      const node = this.store.node(id);
      if (!node)
        return true;
      const path = this.pathOf(id);
      const isHere = this.layout.exists(path) && !this.isOnlyAnothers(node);
      if (this.store.children(id).length || isHere && !this.layout.isEmpty(path))
        return false;
      const went = await this.deleteOnServer(node, isUpToDate);
      if (went && !went.includes(id))
        return false;
      if (isHere)
        this.layout.removeDirIfEmpty(path);
      await this.layout.flush();
      this.forget(id);
      return true;
    });
  }
  async orQueue(call) {
    if (this.offline || !this.isGreeted)
      return false;
    try {
      await this.flushOpsNow();
      await call();
      return true;
    } catch (e) {
      if (isUnreachable(e))
        return false;
      throw e;
    }
  }
  get pendingChanges() {
    return this.store.ops().length;
  }
  async flushOpsNow() {
    let sent = 0;
    for (const op of this.store.ops()) {
      try {
        if (!await this.sendOp(op))
          await this.takeOver(await this.api.getNode(op.nodeId));
        sent++;
      } catch (e) {
        if (!isApiError(e) || isUnreachable(e))
          throw e;
        if (!e.isGone || await this.onServer(op.nodeId)) {
          this.note({ type: "error", message: `A change made while offline couldn't be sent: ${e.message}` });
          await this.takeOver(await this.api.getNode(op.nodeId));
        } else if (await this.wasDeletedItself(op.nodeId))
          await this.removeLocally([op.nodeId]);
        else
          this.forget(op.nodeId);
      }
      this.store.removeOp(op.seq);
    }
    if (sent)
      this.note({ type: "sent", count: sent });
  }
  async sendOp(op) {
    if (op.kind !== "delete")
      await this.sendPlace(op);
    else if (op.arg)
      return (await this.deleteAsKnown(op.nodeId, JSON.parse(op.arg)))[0] === op.nodeId;
    else
      await this.sendDeletion(op.nodeId, (await this.api.getNode(op.nodeId)).parentId);
    return true;
  }
  async wasDeletedItself(id) {
    let last = null;
    let cursor = this.store.cursor;
    try {
      while (cursor !== null) {
        const page = await this.api.changes(cursor, 200);
        for (const c of page.changes)
          if (c.nodeId === id)
            last = c.change;
        cursor = page.hasMore ? page.cursor : null;
      }
    } catch (e) {
      if (!isApiError(e) || e.status !== 410)
        throw e;
    }
    return last === "deleted";
  }
  async sendPlace(op) {
    const isMove = op.kind === "move";
    try {
      await (isMove ? this.sendMove(op.nodeId, op.arg) : this.sendName(op.nodeId, op.arg));
    } catch (e) {
      if (!isApiError(e) || e.status !== 409)
        throw e;
      const node = this.store.node(op.nodeId);
      if (node)
        return this.putOnServer(op.nodeId, node.parentId, node.name);
      const { parentId, name } = await this.api.getNode(op.nodeId);
      await this.putOnServer(op.nodeId, isMove ? op.arg : parentId, isMove ? name : op.arg);
    }
  }
  nodeAtPath(path) {
    const comps = this.namesTo(path);
    return comps && this.items.atPath(comps);
  }
  namesTo(path) {
    const p = resolve3(path);
    return this.layout.inRoot(p) ?? this.layout.inRoot(join6(realPath(dirname5(p)), basename5(p)));
  }
  async dropPaths(parentId, sources) {
    const ids = [];
    const others = [];
    for (const src of sources) {
      const n = this.nodeAtPath(src);
      if (n)
        ids.push(n.id);
      else
        others.push(src);
    }
    const failed = [];
    let moved = 0;
    const toMove = ids.filter((id) => this.store.node(id)?.parentId !== parentId && id !== parentId);
    if (toMove.length) {
      try {
        await this.move(toMove, parentId);
        moved = toMove.length;
      } catch (e) {
        failed.push(e instanceof Error ? e.message : String(e));
      }
    }
    const r = others.length ? await this.importPaths(parentId, others) : { added: 0, waiting: 0, failed: [] };
    return { added: r.added, moved, waiting: r.waiting, failed: [...failed, ...r.failed] };
  }
  importPaths(parentId, sources) {
    return this.copying(this.copyIn(parentId, sources));
  }
  copying(job) {
    const end = job.catch(() => void 0).finally(() => this.copies.delete(end));
    this.copies.add(end);
    return job;
  }
  copies = /* @__PURE__ */ new Set();
  async copyIn(parentId, sources) {
    const folder = () => {
      const node = this.store.node(parentId);
      if (node?.kind !== "folder")
        throw new Error("That folder is gone.");
      return node;
    };
    this.checkpoint();
    folder();
    let added = 0;
    let waiting = 0;
    const failed = [];
    for (const src of sources) {
      const name = sanitize(src.split(/[\\/]/).filter(Boolean).pop() ?? "Untitled");
      let temp = null;
      try {
        temp = this.layout.tempPath(join6(this.pathOf(parentId), name));
        const missing = await this.layout.bring(src, temp, () => this.checkpoint());
        if (await this.sending(() => this.putIn(folder(), name, temp)))
          added++;
        else
          waiting++;
        failed.push(...missing);
      } catch (e) {
        if (e instanceof DriveUnavailable)
          throw e;
        failed.push(`${name}: ${e instanceof Error ? e.message : String(e)}`);
      } finally {
        if (temp)
          this.layout.discard(temp);
      }
    }
    return { added, waiting, failed };
  }
  async putIn(folder, name, temp) {
    const dir = await this.folderFor(folder);
    const dest = this.items.freePath(folder.id, dir, name);
    if (!this.layout.place(temp, dest, null))
      throw new Error("That folder is gone.");
    try {
      await this.handleLocalNow(dest);
      return this.isGreeted;
    } catch (e) {
      if (!isUnreachable(e))
        throw e;
      return false;
    }
  }
  async folderFor(folder) {
    if (this.isGoneHere(folder))
      throw new Error("That folder is gone.");
    if (!folder.isLocal)
      await this.makeFolder(folder.id);
    return this.pathOf(folder.id);
  }
  search(query, underId, limit = 500) {
    const fold2 = (t) => t.normalize("NFD").replace(/[\u0300-\u036f]/g, "").toLowerCase();
    const want = fold2(query.trim());
    if (!want)
      return [];
    const pool = underId ? this.store.subtree(underId).filter((n) => n.id !== underId) : this.store.allNodes();
    const hits = pool.filter((n) => fold2(n.name).includes(want));
    hits.sort((a, b) => a.kind === b.kind ? a.name.localeCompare(b.name, void 0, { numeric: true }) : a.kind === "folder" ? -1 : 1);
    return hits.slice(0, limit).map((n) => this.view(n));
  }
  async exportTo(ids, destDir) {
    const dest = resolve3(destDir);
    if (!isAbsolute3(destDir) || !safeIsDir(dest))
      throw new Error("Choose a folder to copy into.");
    const root = resolve3(this.layout.root);
    if (dest === root || dest.startsWith(root + sep4))
      throw new Error(`That folder is inside ${DRIVE}. Use Move To\u2026 instead.`);
    return this.copying(this.copyOut(ids, dest));
  }
  async copyOut(ids, dest) {
    let copied = 0;
    const failed = [];
    for (const id of ids) {
      const name = this.store.node(id)?.name;
      if (name === void 0)
        continue;
      const temp = this.layout.tempIn(dest);
      try {
        await this.copyTo(id, temp, failed);
        renameSync4(temp, this.layout.freePath(dest, sanitize(name)));
        await certain(dest);
        copied++;
      } catch (e) {
        this.checkpoint();
        failed.push(`${name}: ${e instanceof Error ? e.message : String(e)}`);
      } finally {
        this.layout.discard(temp);
      }
    }
    return { copied, failed };
  }
  async copyTo(id, to, failed) {
    this.checkpoint();
    const node = this.store.node(id);
    if (!node)
      return;
    if (node.kind === "folder") {
      mkdirSync5(to);
      for (const n of this.store.children(id)) {
        try {
          await this.copyTo(n.id, this.layout.freePath(to, sanitize(n.name)), failed);
        } catch (e) {
          this.checkpoint();
          if (isUnreachable(e) || ["ENOSPC", "EDQUOT"].includes(e.code ?? ""))
            throw e;
          failed.push(`${node.name}/${n.name}: ${e instanceof Error ? e.message : String(e)}`);
        }
      }
      return certain(to);
    }
    for (let tries = 0; tries < 3; tries++) {
      const n = this.store.node(id);
      const from = n?.isLocal && this.whereIs(n);
      if (!from)
        break;
      if (await this.layout.copyOut(from, to, () => this.checkpoint()))
        return;
    }
    if (!this.store.node(id)?.remoteVersionId)
      return;
    await this.api.downloadTo(id, to, void 0, this.halting.signal);
  }
  copyOf(id, versionId) {
    const n = this.store.node(id);
    return n?.isLocal && n.localVersionId === versionId && this.isThere(n) && !this.isDirtyOnDisk(n) ? this.pathOf(id) : null;
  }
  seenAs(id) {
    const n = this.store.node(id);
    return n && !this.isOnlyAnothers(n) ? this.layout.stamp(this.pathOf(id)) : null;
  }
  writeText(id, text, seen) {
    return this.sending(async () => {
      const node = this.store.node(id);
      if (!node || node.kind !== "file")
        throw new Error("That file is gone.");
      await this.folderFor(this.store.node(node.parentId));
      let path = this.pathOf(id);
      const temp = this.layout.tempPath(path);
      writeFileSync3(temp, text, { flush: true });
      const isAnother = this.layout.exists(path) && (!seen || this.layout.changed(seen, this.layout.stamp(path)));
      if (isAnother)
        path = this.copyBeside(node, path);
      if (!this.layout.place(temp, path, isAnother ? null : seen))
        throw new Error("That file is gone.");
      const written = this.layout.stamp(path);
      if (!written)
        throw new Error("That file is gone.");
      if (isAnother)
        this.note({ type: "conflict", path: this.pathOf(id), copy: path });
      else {
        if (!seen)
          this.store.setNotHere(id);
        this.store.setDirty(id, true);
      }
      await this.sendNow({ id: isAnother ? null : id, path, sizeBytes: written.size }, `Saved \u201C${basename5(path)}\u201D here`);
      const has2 = [this.nodeAtPath(path), ...this.store.children(node.parentId)].find((n) => n && !this.layout.changed(written, this.layout.stamp(this.pathOf(n.id))));
      return { item: has2 ? this.view(has2) : null, seen: written };
    });
  }
  newTextFile(parentId, rawName) {
    return this.sending(async () => {
      const parent = this.store.node(parentId);
      if (!parent || parent.kind !== "folder")
        throw new Error("That folder is gone.");
      let name = rawName.trim();
      if (!name || name.includes("/") || name === "." || name === "..")
        throw new Error("That name can't be used.");
      if (!/\.[A-Za-z0-9]+$/.test(name))
        name += ".md";
      const dir = await this.folderFor(parent);
      name = this.items.freeName(parentId, dir, name);
      const path = join6(dir, sanitize(name));
      writeFileSync3(path, "", { flag: "wx" });
      await this.sendNow({ id: null, path, sizeBytes: 0 }, `Made \u201C${name}\u201D here`);
      const made = this.nodeAtPath(path);
      return made ? this.view(made) : null;
    });
  }
  async syncNow(asked = false) {
    if (asked)
      this.fetcher.forgetTrouble();
    try {
      await this.catchUp();
      await this.scanAll();
    } catch (e) {
      if (!this.store.getMeta("merge"))
        throw e;
      await this.catchUp();
      await this.scanAll();
    }
  }
};
var before = (seq) => String(BigInt(seq) - 1n);
var PICTURED = ["mov", "mp4", "m4v", "mkv", "webm", "jpg", "jpeg", "heic", "heif", "png", "webp", "tif", "tiff"];
var STAYS = {
  notInside: `it isn't in ${DRIVE}`,
  own: `it is ${DRIVE}'s own`,
  gone: "it isn't there any more",
  location: `a location goes on every device, with everything in it. To delete it, use ${WINDOW}`,
  changed: "it has just been changed",
  noTrash: "there is no Trash for it on this disk"
};
var NEVER = {
  name: "its name isn't in UTF-8 (from an old archive or an old disk?), so it can't sync until it is renamed",
  dot: "Linux can't open a name that ends with a dot on this disk, so it can't sync until it is renamed on a Mac",
  link: "symbolic links are not synced",
  temporary: "programs use such a name for something of their own that doesn't last, so it isn't synced",
  special: "it is neither a file nor a folder",
  loose: "files directly in the Drive's own folder can't sync, so put it in one of the folders there"
};
var UNSURE = "unsure";
var DAY = 24 * 60 * 60 * 1e3;
function safeList(dir, onlyFolders = false) {
  try {
    if (!onlyFolders)
      return readdirSync3(dir);
    return readdirSync3(dir, { withFileTypes: true }).flatMap((e) => e.isDirectory() ? [e.name] : []);
  } catch {
    return [];
  }
}
function safeIsDir(path) {
  try {
    return statSync3(path).isDirectory();
  } catch {
    return false;
  }
}

// src/layout.ts
import { randomBytes } from "node:crypto";
import { accessSync as accessSync3, closeSync as closeSync2, constants as constants3, copyFileSync, lstatSync as lstatSync5, mkdirSync as mkdirSync6, openSync as openSync3, readdirSync as readdirSync4, readlinkSync as readlinkSync2, renameSync as renameSync5, rmdirSync as rmdirSync2, rmSync as rmSync5, statSync as statSync4, unlinkSync as unlinkSync3 } from "node:fs";
import { copyFile, mkdir, open as open3, readdir, realpath, stat, utimes } from "node:fs/promises";
import { basename as basename6, dirname as dirname6, join as join7, relative as relative4, sep as sep5 } from "node:path";
var INCOMING = join7(MARKER_DIR, "incoming");
var BESIDE = ".aqsync-";
var recordedIn = (store) => ({
  get: () => JSON.parse(store.getMeta("renaming") ?? "[]"),
  set: (all) => store.setMeta("renaming", all.length ? JSON.stringify(all) : null)
});
function inMemory() {
  let all = [];
  return { get: () => all, set: (now) => void (all = now) };
}
var Layout = class {
  root;
  temp;
  there;
  also;
  constructor(root, temp, there = () => true, also = {}) {
    this.root = root;
    this.temp = temp;
    this.there = there;
    this.also = also;
    this.halfway = also.halfway ?? inMemory();
  }
  halfway;
  ensure() {
    mkdirSync6(this.root, { recursive: true });
    this.ensureTemp();
  }
  ensureTemp() {
    mkdirSync6(this.temp, { recursive: true });
  }
  clearTemp() {
    for (const dir of [this.temp, join7(this.root, INCOMING)])
      rmSync5(dir, { recursive: true, force: true });
    this.ensureTemp();
  }
  hasRoom(bytes, dest) {
    const disk = this.roomOn(this.top(dest));
    return !disk || disk.freeBytes - bytes >= disk.reserveBytes;
  }
  get room() {
    return this.roomOn(this.root);
  }
  roomOn(dir) {
    const disk = (this.also.space ?? diskSpace)(dir);
    return disk && { ...disk, reserveBytes: reserveFor(disk.totalBytes) };
  }
  top(path) {
    let dir = dirname6(path);
    while (dir.startsWith(this.root + sep5) && !isOwnDisk(dir))
      dir = dirname6(dir);
    return dir.startsWith(this.root + sep5) ? dir : this.root;
  }
  get available() {
    return this.there();
  }
  assertThere() {
    if (!this.there())
      throw new DriveUnavailable();
  }
  disk = null;
  get facts() {
    return this.disk ??= { ...diskFacts(this.root), device: device(this.root), ownDisk: device(this.root) !== device(this.temp) };
  }
  others = /* @__PURE__ */ new Map();
  factsOf(s, path) {
    if (s.dev === this.facts.device)
      return this.facts;
    if (!this.others.has(s.dev))
      this.others.set(s.dev, diskFacts(path));
    return this.others.get(s.dev);
  }
  forgetDisk() {
    this.disk = null;
    this.others.clear();
    this.used.clear();
  }
  unsure = /* @__PURE__ */ new Set();
  changedAt(path) {
    this.unsure.add(dirname6(path));
  }
  async flush(file) {
    if (file) {
      this.changedAt(file);
      await certain(file);
    }
    await this.also.trash?.settle();
    for (const dir of [...this.unsure]) {
      await certain(dir);
      this.unsure.delete(dir);
    }
    this.assertThere();
  }
  changed(recorded, now) {
    return stampChanged(recorded, now);
  }
  hasDate(now, mtimeMs) {
    return Math.abs(now.mtimeMs - mtimeMs) <= slackOf(now);
  }
  now() {
    return Date.now() + 1;
  }
  since(path) {
    try {
      return lstatSync5(path).ctimeMs;
    } catch {
      return this.now();
    }
  }
  pathFor(names) {
    return join7(this.root, ...names.map(sanitize));
  }
  inRoot(path) {
    const names = [];
    for (let dir = path; !this.isRoot(dir); dir = dirname6(dir)) {
      if (dir === dirname6(dir))
        return null;
      names.unshift(basename6(dir));
    }
    return names;
  }
  isRoot(dir) {
    if (dir === this.root)
      return true;
    try {
      const [a, b] = [statSync4(dir), statSync4(this.root)];
      return a.dev === b.dev && a.ino === b.ino;
    } catch {
      return false;
    }
  }
  tempPath(dest) {
    const name = randomBytes(8).toString("hex");
    const top = this.top(dest);
    if (top !== this.root)
      return join7(this.swept(top), `${BESIDE}${name}.part`);
    if (!this.facts.ownDisk)
      return join7(this.temp, name);
    this.assertThere();
    const dir = join7(this.root, INCOMING);
    mkdirSync6(dir, { recursive: true });
    return join7(dir, name);
  }
  swept(top) {
    if (!this.used.has(top)) {
      for (const name of readdirSync4(top))
        if (name.startsWith(BESIDE) && name.endsWith(".part"))
          this.discard(join7(top, name));
    }
    this.used.add(top);
    return top;
  }
  used = /* @__PURE__ */ new Set();
  stamp(path) {
    try {
      const s = statSync4(path);
      return s.isFile() ? this.stampFrom(s, path) : null;
    } catch {
      return null;
    }
  }
  stampFrom(s, path) {
    const { timeSlackMs } = this.factsOf(s, path);
    return { mtimeMs: s.mtimeMs, size: s.size, ino: this.number(s, path), ...timeSlackMs > USUAL_SLACK_MS && { slackMs: timeSlackMs } };
  }
  async restingStamp(path) {
    const first = this.stamp(path);
    const step = (first ? slackOf(first) : 0) + 10;
    for (let now = first; now && !this.changed(first, now); now = this.stamp(path)) {
      const age2 = Date.now() - now.mtimeMs;
      if (age2 < -1 || age2 >= step)
        return certain(path).then(() => now);
      await new Promise((r) => setTimeout(r, step - age2 + 1));
    }
    return null;
  }
  inode(path) {
    try {
      return this.number(statSync4(path), path);
    } catch {
      return 0;
    }
  }
  number(s, path) {
    const isOurs2 = s.dev === this.facts.device;
    if (!isOurs2 && s.isDirectory() && isOwnDisk(path))
      return 0;
    if (!this.factsOf(s, path).stableInodes)
      return 0;
    return isOurs2 ? s.ino : -s.ino;
  }
  exists(path) {
    try {
      lstatSync5(path);
      return true;
    } catch {
      return false;
    }
  }
  has(path, kind) {
    try {
      const s = lstatSync5(path);
      return s.isSymbolicLink() || s.isDirectory() === (kind === "folder");
    } catch {
      return !isGone(path);
    }
  }
  isFolder(path) {
    try {
      return statSync4(path).isDirectory();
    } catch {
      return false;
    }
  }
  canWriteIn(dir) {
    try {
      accessSync3(dir, constants3.W_OK | constants3.X_OK);
      return true;
    } catch {
      return false;
    }
  }
  isLink(path) {
    try {
      return lstatSync5(path).isSymbolicLink();
    } catch {
      return false;
    }
  }
  ownDisk(path) {
    if (!isOwnDisk(path))
      return null;
    let sig;
    try {
      const s = statSync4(path);
      sig = [this.isLink(path) ? readlinkSync2(path) : "", s.dev, s.ino, s.birthtimeMs].join();
    } catch {
      return null;
    }
    let known = this.disks.get(path);
    if (known?.sig !== sig)
      this.disks.set(path, known = { sig, disk: ownDisk(path) });
    return known.disk;
  }
  disks = /* @__PURE__ */ new Map();
  otherDisk(path) {
    const [own, its] = [device(this.root), device(path)];
    return own === null || its === null || own === its ? null : this.diskName(path) ?? "";
  }
  diskName(path) {
    return driveName(realPath(path));
  }
  takesForOne(a, b) {
    if (a === b)
      return this.exists(a);
    try {
      if (dirname6(a) !== dirname6(b)) {
        const [dir, other] = [statSync4(dirname6(a)), statSync4(dirname6(b))];
        if (dir.dev !== other.dev || dir.ino !== other.ino)
          return false;
      }
      const [x, y] = [lstatSync5(a), lstatSync5(b)];
      if (x.dev === y.dev && x.ino === y.ino && (x.isDirectory() || x.nlink === 1))
        return true;
    } catch {
      return false;
    }
    if (fold(basename6(a)) !== fold(basename6(b)))
      return false;
    const names = namesIn(dirname6(a));
    return !(names.includes(basename6(a)) && names.includes(basename6(b)));
  }
  mayHaveOtherNames(path) {
    const [dir, name] = [dirname6(path), basename6(path)];
    return [.../* @__PURE__ */ new Set([flip(name, /[a-z]/gi), flip(name, /\p{L}/gu), `${name}.`])].some((n) => n !== name && this.exists(join7(dir, n)));
  }
  listedAs(path) {
    const [dir, name] = [dirname6(path), basename6(path)];
    if (!this.mayHaveOtherNames(path))
      return name;
    const names = namesIn(dir);
    if (names.includes(name))
      return name;
    return names.find((n) => fold(n) === fold(name) && this.takesForOne(join7(dir, n), path)) ?? name;
  }
  otherName(path) {
    const listed = this.listedAs(path);
    return writesSo(basename6(path), listed) ? null : listed;
  }
  folds(dir) {
    for (let at = dir; at === this.root || at.startsWith(this.root + sep5); at = dirname6(at)) {
      const names = namesIn(at);
      const name = names.find((n) => /[a-z]/i.test(n));
      if (name) {
        const other = flip(name, /[a-z]/gi);
        return !names.includes(other) && this.exists(join7(at, other));
      }
      if (isOwnDisk(at))
        break;
    }
    return true;
  }
  mkdir(path) {
    this.assertThere();
    try {
      mkdirSync6(path);
    } catch (e) {
      if (e.code === "EEXIST")
        return this.isFolder(path);
      if (e.code !== "ENOENT" && e.code !== "ENOTDIR")
        throw e;
      return false;
    }
    this.changedAt(path);
    return true;
  }
  place(temp, dest, old) {
    this.assertThere();
    if (this.exists(dest) && (!old || this.changed(old, this.stamp(dest))))
      return false;
    try {
      renameSync5(temp, dest);
    } catch (e) {
      if (e.code === "ENOTDIR" || e.code === "ENOENT" && !this.exists(dirname6(dest)))
        return false;
      if (e.code !== "EXDEV")
        throw e;
      if (this.isFolder(temp))
        return false;
      const beside = join7(dirname6(dest), `${BESIDE}${randomBytes(6).toString("hex")}.part`);
      try {
        copyFileSync(temp, beside);
        certainNow(beside);
        renameSync5(beside, dest);
      } catch (err) {
        rmSync5(beside, { force: true });
        throw err;
      }
      unlinkSync3(temp);
    }
    this.changedAt(dest);
    return true;
  }
  move(from, to) {
    this.assertThere();
    if (this.exists(to))
      return this.takesForOne(from, to) && this.writeAs(to);
    if (to.startsWith(from + sep5))
      return false;
    try {
      renameSync5(from, to);
    } catch (e) {
      if (e.code !== "ENOENT" && e.code !== "ENOTDIR")
        throw e;
      return false;
    }
    this.changedAt(from);
    this.changedAt(to);
    return true;
  }
  writeAs(path) {
    this.assertThere();
    const [dir, name, listed] = [dirname6(path), basename6(path), this.otherName(path)];
    if (!listed)
      return true;
    const between = betweenNames(randomBytes(6).toString("hex"), listed);
    const others = this.halfway.get();
    this.halfway.set([...others, [relative4(this.root, join7(dir, listed)), relative4(this.root, join7(dir, between))]]);
    let folder = null;
    try {
      folder = openSync3(dir, "r");
      const at = process.platform === "linux" ? `/proc/self/fd/${folder}` : dir;
      renameSync5(join7(at, listed), join7(at, between));
      if (!this.exists(join7(at, name))) {
        renameSync5(join7(at, between), join7(at, name));
        certainOpen(folder);
        this.halfway.set(others);
        return true;
      }
    } catch (e) {
      if (e.code !== "ENOENT" && e.code !== "ENOTDIR") {
        this.goBack();
        throw e;
      }
    } finally {
      if (folder !== null)
        closeSync2(folder);
    }
    this.goBack();
    return false;
  }
  goBack(dir) {
    const all = this.halfway.get();
    const isThis = (here) => ([, between]) => basename6(between) === basename6(here);
    const inDir = (dir ? namesIn(dir) : []).filter(isBetweenNames).map((name) => join7(dir, name));
    const errors = [];
    let left = all;
    for (const here of dir ? inDir : all.map(([, between]) => join7(this.root, between))) {
      const [folder, known] = [dirname6(here), all.find(isThis(here))];
      if (!dir && !this.exists(folder))
        continue;
      try {
        if (this.exists(here))
          renameSync5(here, this.freePath(folder, known ? basename6(known[0]) : nameBefore(basename6(here))));
        certainNow(folder);
        left = left.filter((half) => half !== known);
      } catch (e) {
        errors.push(e);
      }
    }
    if (left.length < all.length)
      this.halfway.set(left);
    if (errors.length)
      throw errors[0];
  }
  copy(from, to) {
    mkdirSync6(dirname6(to), { recursive: true });
    copyFileSync(from, to);
  }
  discard(temp) {
    rmSync5(temp, { recursive: true, force: true });
  }
  async bring(from, temp, go) {
    const failed = [];
    const copy = async (path, to, around) => {
      go();
      const s = await stat(path);
      if (s.isDirectory()) {
        const real = await realpath(path);
        if (around.some((dir) => (dir + sep5).startsWith(real + sep5)))
          throw new Error("this folder would be copied into itself");
        await mkdir(to);
        for (const name of await readdir(path)) {
          try {
            await copy(join7(path, name), join7(to, name), [...around, real]);
          } catch (e) {
            go();
            if (e.code === "ENOSPC" || e.code === "EDQUOT")
              throw e;
            failed.push(`${relative4(dirname6(from), join7(path, name))}: ${e.message}`);
          }
        }
      } else if (!s.isFile())
        throw new Error("it is neither a file nor a folder");
      else if (!await isCloned(path, to)) {
        if (!this.hasRoom(s.size, to))
          throw Object.assign(new Error("there isn't enough room for it on this disk"), { code: "ENOSPC" });
        await copyBytes(path, to, go);
      }
      await utimes(to, s.atime, s.mtime).catch(() => {
      });
      await certain(to);
    };
    await copy(from, temp, [await realpath(this.root), await realpath(dirname6(temp))]);
    return failed;
  }
  tempIn(dir) {
    return join7(this.swept(dir), `${BESIDE}${randomBytes(8).toString("hex")}.part`);
  }
  freePath(dir, name) {
    return join7(dir, uniqueName(name, { has: (n) => this.exists(join7(dir, n)) }));
  }
  async copyOut(from, to, go) {
    const was = this.stamp(from);
    this.discard(to);
    try {
      if (!await isCloned(from, to))
        await copyBytes(from, to, go);
    } catch (e) {
      if (e.code !== "ENOENT" || this.exists(from))
        throw e;
      return false;
    }
    if (!was || this.changed(was, this.stamp(from)))
      return false;
    await utimes(to, was.mtimeMs / 1e3, was.mtimeMs / 1e3).catch(() => {
    });
    await certain(to);
    return true;
  }
  hasTrash(path) {
    return this.also.trash?.has(path) ?? false;
  }
  async throwAway(path, goes) {
    this.assertThere();
    const to = await this.also.trash?.take(path, goes && (() => this.isStill(path, goes)));
    if (to)
      this.changedAt(path);
    return to ?? null;
  }
  isStill(path, goes) {
    const as = goes.get(path);
    if (as)
      return !this.changed(as, this.stamp(path));
    if (as === void 0 || isOwnDisk(path))
      return false;
    const recorded = (at) => goes.has(at) ? at : [...goes.keys()].find((p) => dirname6(p) === path && fold(basename6(p)) === fold(basename6(at)) && this.takesForOne(p, at)) ?? at;
    try {
      return readdirSync4(path).every((name) => isViewSetting(name) || this.isStill(recorded(join7(path, name)), goes));
    } catch {
      return false;
    }
  }
  remove(path, as) {
    if (as !== void 0 && this.changed(as, this.stamp(path)))
      return false;
    try {
      unlinkSync3(path);
      this.changedAt(path);
    } catch (e) {
      if (e.code !== "ENOENT" && e.code !== "ENOTDIR")
        throw e;
    }
    return true;
  }
  isEmpty(dir) {
    try {
      return readdirSync4(dir).every(isViewSetting);
    } catch {
      return false;
    }
  }
  removeDirIfEmpty(path) {
    if (!this.isEmpty(path))
      return false;
    try {
      for (const name of readdirSync4(path))
        if (isViewSetting(name))
          unlinkSync3(join7(path, name));
      rmdirSync2(path);
    } catch {
      return false;
    }
    this.changedAt(path);
    return true;
  }
  async sameBytes(a, b) {
    const files = [];
    try {
      for (const path of [a, b])
        files.push(await open3(path, "r"));
      const [fa, fb] = files;
      if ((await fa.stat()).size !== (await fb.stat()).size)
        return false;
      const ba = Buffer.allocUnsafe(1 << 22);
      const bb = Buffer.allocUnsafe(1 << 22);
      for (; ; ) {
        const [{ bytesRead: na }, { bytesRead: nb }] = await Promise.all([fa.read(ba, 0, ba.length, null), fb.read(bb, 0, bb.length, null)]);
        if (na !== nb)
          return false;
        if (na === 0)
          return true;
        if (!ba.subarray(0, na).equals(bb.subarray(0, nb)))
          return false;
      }
    } catch {
      return false;
    } finally {
      for (const f of files)
        await f.close();
    }
  }
};
var isCloned = (from, to) => copyFile(from, to, constants3.COPYFILE_FICLONE_FORCE | constants3.COPYFILE_EXCL).then(() => true, () => false);
async function copyBytes(from, to, go) {
  const files = [];
  try {
    files.push(await open3(from, "r"), await open3(to, "wx"));
    const buf = Buffer.allocUnsafe(1 << 22);
    for (let n; n = (await files[0].read(buf, 0, buf.length, null)).bytesRead; go())
      await files[1].writeFile(buf.subarray(0, n));
  } finally {
    for (const f of files)
      await f.close();
  }
}
var flip = (name, letters) => name.replace(letters, (c) => c === c.toLowerCase() ? c.toUpperCase() : c.toLowerCase());
function namesIn(dir) {
  try {
    return readdirSync4(dir);
  } catch {
    return [];
  }
}
function device(path) {
  try {
    return statSync4(path).dev;
  } catch {
    return null;
  }
}
var USUAL_SLACK_MS = 1;
var slackOf = (stamp2) => stamp2.slackMs ?? USUAL_SLACK_MS;
function stampChanged(recorded, now) {
  if (!recorded || !now)
    return recorded !== now;
  const slackMs = Math.max(slackOf(recorded), slackOf(now));
  return recorded.size !== now.size || Math.abs(recorded.mtimeMs - now.mtimeMs) > slackMs || recorded.ino !== 0 && now.ino !== 0 && recorded.ino !== now.ino;
}

// src/trash.ts
import { execFile as execFile2 } from "node:child_process";
import { lstatSync as lstatSync6, mkdirSync as mkdirSync7, readdirSync as readdirSync5, realpathSync as realpathSync3, renameSync as renameSync6, rmdirSync as rmdirSync3, rmSync as rmSync6, statSync as statSync5, unlinkSync as unlinkSync4, writeFileSync as writeFileSync4 } from "node:fs";
import { basename as basename7, dirname as dirname7, join as join8, relative as relative5 } from "node:path";
var Trash = class {
  own;
  constructor(own) {
    this.own = own;
  }
  unsure = /* @__PURE__ */ new Map();
  cloned = [];
  has(path) {
    try {
      return this.placeFor(path) !== null;
    } catch {
      return false;
    }
  }
  async take(path, isStill = () => true) {
    if (!isStill())
      return null;
    let spot = null;
    let cloned = [];
    try {
      spot = this.spotFor(path);
      if (!spot || !isStill())
        return leave(spot);
      try {
        renameSync6(path, spot.file);
      } catch (e) {
        if (e.code !== "EXDEV")
          return leave(spot);
        cloned = everythingIn(path);
        if (!await isCloned2(path, spot.file) || !isStill())
          return leave(spot);
      }
    } catch {
      return leave(spot);
    }
    this.cloned.push(...cloned);
    const inThere = this.unsure.get(spot.trash) ?? /* @__PURE__ */ new Set();
    for (const it of [spot.info, ...cloned.map((c) => join8(spot.file, relative5(path, c.path))), dirname7(spot.info), dirname7(spot.file)])
      inThere.add(it);
    this.unsure.set(spot.trash, inThere);
    return spot.file;
  }
  async settle() {
    const cloned = this.cloned;
    this.cloned = [];
    for (const [trash, paths2] of this.unsure) {
      if (paths2.size < MANY || !await isDiskCertain(trash))
        for (const path of paths2)
          await certain(path);
      this.unsure.delete(trash);
    }
    for (let i = cloned.length - 1; i >= 0; i--) {
      removeAsItWas(cloned[i]);
      if (i % 100 === 0)
        await new Promise((done) => setImmediate(done));
    }
  }
  spotFor(path) {
    const place = this.placeFor(path);
    if (!place)
      return null;
    for (const dir of ["files", "info"])
      mkdirSync7(join8(place.trash, dir), { recursive: true, mode: 448 });
    const text = `[Trash Info]
Path=${place.path.split("/").map(encodeURIComponent).join("/")}
DeletionDate=${localTime(/* @__PURE__ */ new Date())}
`;
    let name = basename7(path).replace(/\.+$/, "") || "_";
    for (let count = 1; ; count++) {
      const as = count === 1 ? name : name.replace(/^([^.]*)/, `$1.${count}`);
      const [file, info] = [join8(place.trash, "files", as), join8(place.trash, "info", `${as}.trashinfo`)];
      if (lstatSync6(file, { throwIfNoEntry: false }))
        continue;
      try {
        writeFileSync4(info, text, { flag: "wx", mode: 384 });
        return { trash: place.trash, file, info };
      } catch (e) {
        if (e.code === "ENAMETOOLONG")
          [name, count] = [[...name].slice(20).join(""), 0];
        else if (e.code !== "EEXIST")
          throw e;
        if (!name)
          throw e;
      }
    }
  }
  placeFor(path) {
    mkdirSync7(this.own, { recursive: true, mode: 448 });
    const dir = realpathSync3(dirname7(path));
    if (statSync5(dir).dev === statSync5(this.own).dev)
      return { trash: this.own, path };
    const table = mounts();
    const [mount, home] = [mountOf(dir, table), mountOf(realpathSync3(this.own), table)];
    if (!mount || mount.point === home?.point || mount.type === "btrfs" && mount.source === home?.source)
      return { trash: this.own, path };
    const trash = isShown(mount) ? topmost(mount.point) : null;
    return trash === null ? null : { trash, path: relative5(mount.point, join8(dir, basename7(path))) };
  }
};
var MANY = 12;
var isDiskCertain = (dir) => didRun("sync", "-f", "--", dir);
var didRun = (program, ...args) => new Promise((done) => execFile2(program, args, (error) => done(!error)));
function leave(spot) {
  if (spot)
    for (const it of [spot.file, spot.info])
      rmSync6(it, { recursive: true, force: true });
  return null;
}
function topmost(top) {
  const user = String(process.getuid());
  const shared = join8(top, ".Trash");
  const isOurs2 = (dir) => {
    try {
      mkdirSync7(dir, { mode: 448 });
    } catch (e) {
      if (e.code !== "EEXIST")
        return false;
    }
    const s = lstatSync6(dir);
    return s.isDirectory() && s.uid === process.getuid();
  };
  try {
    const s = lstatSync6(shared);
    if (s.isDirectory() && s.mode & 512 && isOurs2(join8(shared, user)))
      return join8(shared, user);
  } catch {
  }
  const own = join8(top, `.Trash-${user}`);
  return isOurs2(own) ? own : null;
}
var SYSTEM_DISKS = /* @__PURE__ */ new Set(["autofs", "ecryptfs", "fuse.gvfsd-fuse", "fuse.portal", "overlay", "ramfs", "tmpfs"]);
var SYSTEM_PLACES = /* @__PURE__ */ new Set(["/", "/home", "/media", "/mnt", "/opt", "/root", "/run", "/srv", "/tmp", "/usr", "/usr/local", "/usr/src", "/var", "/var/home", "/var/local", "/var/tmp"]);
var isShown = (m) => m.root === "/" && !SYSTEM_DISKS.has(m.type) && !SYSTEM_PLACES.has(m.point);
var isCloned2 = (from, to) => didRun("cp", "-a", "--reflink=always", "-T", "--", from, to);
function everythingIn(path) {
  const was = lstatSync6(path);
  return [{ path, was }, ...was.isDirectory() ? readdirSync5(path).flatMap((name) => everythingIn(join8(path, name))) : []];
}
function removeAsItWas({ path, was }) {
  try {
    if (was.isDirectory())
      return rmdirSync3(path);
    const now = lstatSync6(path);
    if (now.ino === was.ino && now.mtimeMs === was.mtimeMs && now.size === was.size)
      unlinkSync4(path);
  } catch (e) {
    if (!["ENOENT", "ENOTDIR", "ENOTEMPTY", "EBUSY"].includes(e.code))
      throw e;
  }
}
function localTime(at) {
  return new Date(at.getTime() - at.getTimezoneOffset() * 6e4).toISOString().slice(0, 19);
}

// src/watcher.ts
import { lstatSync as lstatSync7, readdirSync as readdirSync6, statSync as statSync6, watch } from "node:fs";
import { dirname as dirname8, join as join9, resolve as resolve4 } from "node:path";
function look2(path, stat2) {
  try {
    return stat2(path);
  } catch {
    return null;
  }
}
function folderAt(path) {
  const s = look2(path, statSync6);
  return s?.isDirectory() ? `${s.dev}:${s.ino}:${s.birthtimeMs}` : null;
}
function signature(path) {
  const s = look2(path, statSync6);
  return s ? `${s.size}:${s.mtimeMs}:${s.ino}` : "missing";
}
var QuietWatcher = class {
  onQuiet;
  quietMs;
  options;
  root;
  folders = /* @__PURE__ */ new Map();
  pending = /* @__PURE__ */ new Map();
  isOn = false;
  constructor(root, onQuiet, quietMs = 2e3, options = {}) {
    this.onQuiet = onQuiet;
    this.quietMs = quietMs;
    this.options = options;
    this.root = resolve4(root);
  }
  start() {
    this.isOn = true;
    const failed = [...this.watchAll(this.root)].find((e) => e);
    if (failed)
      throw failed;
  }
  async lookAgain() {
    if (!this.isOn)
      return;
    let failed = null;
    for (const e of this.watchAll(this.root)) {
      failed ??= e;
      await new Promise((r) => setImmediate(r));
      if (!this.isOn)
        return;
    }
    if (failed)
      throw failed;
  }
  *watchAll(folder, isNew = false) {
    const which = folderAt(folder);
    const known = this.folders.get(folder);
    if (known && known.which !== which)
      this.forget(folder);
    if (!which || this.isInside(folder, which))
      return;
    let entries;
    try {
      if (!this.folders.has(folder)) {
        this.folders.set(folder, { which, watcher: this.watch(folder), inside: /* @__PURE__ */ new Set() });
        this.folders.get(dirname8(folder))?.inside.add(folder);
      }
      entries = readdirSync6(folder, { withFileTypes: true });
    } catch (e) {
      this.forget(folder);
      const isFine = ["ENOENT", "ENOTDIR", "EACCES"].includes(e.code);
      yield isFine ? null : e;
      return;
    }
    yield null;
    for (const entry of entries) {
      const path = join9(folder, entry.name);
      if (this.options.skip?.(path))
        continue;
      if (isNew)
        this.touch(path);
      if (this.isFolder(path, entry))
        yield* this.watchAll(path, isNew);
    }
  }
  watch(folder) {
    const watcher = watch(folder, (event, name) => {
      if (name === null || this.folders.get(folder)?.watcher !== watcher)
        return;
      const path = join9(folder, name);
      if (this.options.skip?.(path))
        return;
      this.touch(path);
      if (event !== "rename")
        return;
      if (this.folders.has(path) && this.folders.get(path).which === folderAt(path))
        return;
      this.forget(path);
      if (!this.isFolder(path))
        return;
      const failed = [...this.watchAll(path, true)].find((e) => e);
      if (failed)
        this.options.onError?.(failed);
    });
    return watcher.on("error", (e) => {
      this.forget(folder);
      this.options.onError?.(e);
    });
  }
  isFolder(path, entry = look2(path, lstatSync7)) {
    return !!entry && (entry.isDirectory() || entry.isSymbolicLink() && !!this.options.isOurs?.(path));
  }
  isInside(path, which) {
    while (path !== this.root) {
      path = dirname8(path);
      if (this.folders.get(path)?.which === which)
        return true;
    }
    return false;
  }
  forget(folder) {
    const known = this.folders.get(folder);
    if (!known)
      return;
    for (const path of known.inside)
      this.forget(path);
    known.watcher.close();
    this.folders.delete(folder);
    this.folders.get(dirname8(folder))?.inside.delete(folder);
  }
  touch(path) {
    const prev = this.pending.get(path);
    if (prev)
      clearTimeout(prev.timer);
    this.schedule(path, signature(path));
  }
  schedule(path, sig) {
    const timer = setTimeout(() => {
      const now = signature(path);
      if (now !== sig) {
        this.schedule(path, now);
        return;
      }
      this.pending.delete(path);
      this.onQuiet(path);
    }, this.quietMs);
    timer.unref?.();
    this.pending.set(path, { sig, timer });
  }
  get waitingCount() {
    return this.pending.size;
  }
  stop() {
    this.isOn = false;
    for (const { watcher } of this.folders.values())
      watcher.close();
    this.folders.clear();
    for (const p of this.pending.values())
      clearTimeout(p.timer);
    this.pending.clear();
  }
};

// src/daemon.ts
var Daemon = class {
  paths;
  opts;
  api;
  store;
  layout;
  engine;
  watcher;
  stream = null;
  stopped = false;
  timers = [];
  status;
  statusTimer = null;
  busy = 0;
  library;
  active = false;
  era = 0;
  opening = false;
  onStatus = null;
  constructor(paths2, session, opts = {}) {
    this.paths = paths2;
    this.opts = opts;
    mkdirSync8(paths2.state, { recursive: true, mode: 448 });
    this.api = new DriveApi(session.server, session.token);
    this.store = new Store(storeFile(paths2));
    const root = currentRoot(paths2, this.store);
    this.library = new LibraryRoot(root, defaultRoot(paths2, this.store), this.store, paths2.apart);
    this.layout = new Layout(root, tempDir(paths2), () => this.library.there(), { trash: new Trash(paths2.trash), halfway: recordedIn(this.store) });
    this.layout.ensureTemp();
    this.engine = new SyncEngine(this.api, this.store, this.layout, {
      deviceName: session.deviceName,
      deviceId: session.deviceId,
      deletedDir: paths2.deleted,
      beforeLeaving: () => this.library.renewEdition()
    });
    const items = new Items(this.store, this.layout);
    const inLibrary = (path) => relative6(root, path).split(sep6);
    this.watcher = new QuietWatcher(root, (p) => this.run(() => this.engine.handleLocal(p)), opts.quietMs ?? 2e3, {
      onError: (e) => this.fail(`watcher: ${e.message}`),
      skip: (path) => isIgnored(inLibrary(path)),
      isOurs: (link) => items.atPath(inLibrary(link))?.kind === "folder"
    });
    this.status = {
      state: "starting",
      server: session.server,
      device: session.deviceName,
      root,
      location: locationState(root, defaultRoot(paths2, this.store), false),
      move: null,
      cursor: this.store.cursor,
      connected: false,
      mustSignIn: false,
      waitingToSettle: 0,
      waitingOnLease: [],
      pendingChanges: 0,
      recentConflicts: [],
      uploading: [],
      toSend: null,
      downloading: null,
      noRoom: null,
      leaving: null,
      mustChoose: this.store.mustChoose,
      asks: [],
      lastError: null,
      updatedAt: (/* @__PURE__ */ new Date()).toISOString()
    };
    this.engine.on("event", (e) => this.onEvent(e));
    this.engine.on("progress", () => this.touchStatus());
  }
  log(line) {
    (this.opts.log ?? ((l) => console.log(l)))(line);
  }
  onEvent(e) {
    switch (e.type) {
      case "conflict":
        this.status.recentConflicts = [{ at: (/* @__PURE__ */ new Date()).toISOString(), path: e.path, copy: e.copy }, ...this.status.recentConflicts].filter((c) => Date.now() - Date.parse(c.at) < 7 * 864e5).slice(0, 50);
        this.log(`conflict: kept both \u2014 ${e.copy}`);
        break;
      case "error":
        this.fail(e.message);
        break;
      case "pulled":
        if (e.applied)
          this.log(`pulled ${e.applied} change(s)`);
        break;
      case "bootstrapped":
        this.log(`listed the library: ${e.nodes} item(s)`);
        break;
      case "unsure":
        this.log("the server doesn't have something that it should have: comparing everything with it");
        void this.run(() => this.engine.syncNow());
        break;
      case "merged":
        this.log("this is another server than before, or an older copy of it: what it doesn't have goes up again");
        break;
      case "waiting":
        this.log(`waiting for ${e.holder} to close ${e.path}`);
        break;
      case "noRoom":
        this.log(`no room for ${e.files} file(s), ${e.bytes} bytes`);
        break;
      default:
        this.log(`${e.type}: ${"path" in e ? e.path : "what" in e ? e.what : ""}${"reason" in e ? ` (${e.reason})` : ""}`);
    }
    this.touchStatus();
  }
  isSignedOut(e) {
    if (!isApiError(e) || e.status !== 401)
      return false;
    if (!this.status.mustSignIn)
      this.log("the server doesn't take this sign-in any more: sign in again");
    this.status.mustSignIn = true;
    this.touchStatus();
    return true;
  }
  fail(message) {
    if (this.stopped)
      return;
    this.status.lastError = message;
    this.log(`error: ${message}`);
    this.touchStatus();
  }
  async run(job) {
    this.busy++;
    this.touchStatus();
    try {
      await job();
    } catch (e) {
      if (this.stopped)
        return;
      if (e instanceof DriveUnavailable || !this.library.there())
        this.look();
      else if (!this.isSignedOut(e))
        this.fail(String(e instanceof Error ? e.message : e));
    } finally {
      this.busy--;
      this.touchStatus();
    }
  }
  touchStatus() {
    if (this.statusTimer || this.stopped)
      return;
    this.statusTimer = setTimeout(() => {
      this.statusTimer = null;
      this.writeStatus();
    }, 250);
    this.statusTimer.unref?.();
  }
  currentStatus() {
    const s = this.status;
    s.cursor = this.store.cursor;
    s.waitingToSettle = this.watcher.waitingCount;
    s.waitingOnLease = [...this.engine.waiting.values()];
    s.pendingChanges = this.engine.pendingChanges;
    s.uploading = this.engine.uploading;
    s.toSend = this.engine.toSend;
    s.downloading = this.engine.downloading;
    s.noRoom = this.engine.noRoom;
    s.leaving = this.store.toLeave;
    s.mustChoose = this.store.mustChoose;
    this.engine.offline = !s.connected && s.state !== "starting";
    s.location = locationState(this.layout.root, defaultRoot(this.paths, this.store), this.active, this.library.missing);
    if (!this.active) {
      s.state = "unavailable";
      s.updatedAt = (/* @__PURE__ */ new Date()).toISOString();
      return s;
    }
    if (s.state === "unavailable")
      s.state = "starting";
    const isBusy = this.busy > 0 || s.waitingToSettle > 0 || s.toSend !== null || s.downloading !== null || this.engine.isLettingGo;
    s.state = !s.connected ? s.state === "starting" ? "starting" : "offline" : isBusy ? "syncing" : "up to date";
    s.updatedAt = (/* @__PURE__ */ new Date()).toISOString();
    return s;
  }
  writeStatus() {
    const file = statusFile(this.paths);
    mkdirSync8(dirname9(file), { recursive: true });
    const tmp = `${file}.tmp`;
    const status2 = this.currentStatus();
    writeFileSync5(tmp, JSON.stringify(status2, null, 2) + "\n");
    renameSync7(tmp, file);
    this.onStatus?.();
  }
  async start(rebuild = true) {
    this.log(`aquarius-sync: ${this.layout.root} \u21C4 ${this.status.server} as ${this.status.device}`);
    if (this.library.open(rebuild))
      await this.begin();
    else
      this.log(`Drive location unavailable: ${this.library.missing ?? this.layout.root}. Nothing is deleted; syncing starts when it is back.`);
    if (this.stopped)
      return;
    const every = (ms, job) => this.timers.push(setInterval(() => void (this.active && this.run(job)), ms));
    every(this.opts.rescanMs ?? 10 * 6e4, () => this.lookAtAll());
    every(this.opts.leaseRetryMs ?? 5 * 6e4, () => this.engine.retryWaiting());
    this.timers.push(setInterval(() => this.look(), this.opts.watchMs ?? 2e3));
    this.writeStatus();
  }
  async begin() {
    this.active = true;
    const era = ++this.era;
    const current = () => this.active && this.era === era && !this.stopped;
    this.layout.forgetDisk();
    this.layout.clearTemp();
    saveSettings(this.store, this.paths);
    await this.run(() => this.engine.catchUp());
    if (!current())
      return;
    try {
      this.watcher.start();
    } catch (e) {
      this.fail(`watcher: ${e instanceof Error ? e.message : String(e)}`);
    }
    void this.run(() => this.engine.scanAll());
    void this.follow(era);
  }
  async lookAtAll() {
    try {
      await this.watcher.lookAgain();
    } finally {
      await this.engine.scanAll();
    }
  }
  asksTurn = 0;
  async hearAsks() {
    const turn = ++this.asksTurn;
    const asks = await this.api.asks().catch(() => null);
    if (turn !== this.asksTurn || !asks)
      return;
    this.status.asks = asks;
    this.touchStatus();
  }
  async answer(id, yes) {
    try {
      await this.api.answerAsk(id, yes);
    } finally {
      await this.hearAsks();
    }
  }
  look() {
    if (this.stopped || this.opening)
      return;
    if (this.library.there() && this.active)
      return;
    if (this.library.open()) {
      if (this.active)
        return;
      this.log(`the Drive folder is back: ${this.layout.root}`);
      this.opening = true;
      void this.begin().finally(() => this.opening = false);
    } else if (this.active) {
      this.active = false;
      this.watcher.stop();
      this.engine.pause();
      this.stream?.close();
      this.status.connected = false;
      this.log(`Drive location unavailable: ${this.library.missing ?? this.layout.root}. Syncing is paused; nothing is deleted.`);
    } else
      return;
    this.touchStatus();
  }
  async follow(era) {
    const over = () => this.stopped || !this.active || this.era !== era;
    let delay = 1e3;
    while (!over()) {
      const handle = this.api.openStream((msg) => {
        if (over())
          return;
        if (msg.type === "hello" || msg.type === "asks")
          void this.hearAsks();
        if (msg.type === "hello" || msg.type === "cursor") {
          if (!this.status.connected) {
            this.status.connected = true;
            this.status.mustSignIn = false;
            this.engine.offline = false;
            this.log("connected");
            delay = 1e3;
            void this.run(() => this.engine.syncNow());
          } else
            void this.run(() => this.engine.pull());
        }
      });
      this.stream = handle;
      const err = await handle.closed;
      if (this.stream === handle)
        this.stream = null;
      if (over())
        break;
      this.isSignedOut(err);
      if (this.status.connected)
        this.log(`disconnected${err ? `: ${err.message}` : ""}`);
      this.status.connected = false;
      this.status.state = "offline";
      this.engine.offline = true;
      this.touchStatus();
      await new Promise((r) => setTimeout(r, delay));
      delay = Math.min(delay * 2, 6e4);
    }
  }
  async stop(settle = false) {
    this.stopped = true;
    this.stream?.close();
    this.watcher.stop();
    for (const t of this.timers)
      clearInterval(t);
    const halted = this.engine.halt();
    await (settle ? halted : Promise.race([halted, new Promise((r) => setTimeout(r, 5e3).unref())]));
    if (this.statusTimer)
      clearTimeout(this.statusTimer);
    this.status.connected = false;
    this.writeStatus();
    this.store.close();
  }
};

// src/bookmark.ts
import { existsSync as existsSync6, mkdirSync as mkdirSync9, readFileSync as readFileSync5, writeFileSync as writeFileSync6 } from "node:fs";
import { homedir as homedir3 } from "node:os";
import { dirname as dirname10, join as join10 } from "node:path";
import { pathToFileURL } from "node:url";
function bookmarksFile(env = process.env) {
  return join10(env.XDG_CONFIG_HOME ?? join10(homedir3(), ".config"), "gtk-3.0", "bookmarks");
}
function addFilesBookmark(paths2, env = process.env, file = bookmarksFile(env)) {
  if (env.AQUARIUS_SYNC_NO_BOOKMARK)
    return false;
  const marker = join10(paths2.state, "bookmark-added");
  if (existsSync6(marker))
    return false;
  const uri = pathToFileURL(paths2.root).href.replace(/\/$/, "");
  let text = "";
  try {
    text = readFileSync5(file, "utf8");
  } catch {
    text = "";
  }
  mkdirSync9(paths2.state, { recursive: true });
  const has2 = text.split("\n").some((line) => line === uri || line.startsWith(`${uri} `));
  if (!has2) {
    mkdirSync9(dirname10(file), { recursive: true });
    writeFileSync6(file, `${text}${text && !text.endsWith("\n") ? "\n" : ""}${uri} ${DRIVE}
`);
  }
  writeFileSync6(marker, (/* @__PURE__ */ new Date()).toISOString());
  return !has2;
}
function moveFilesBookmark(from, to, env = process.env, file = bookmarksFile(env)) {
  if (env.AQUARIUS_SYNC_NO_BOOKMARK)
    return;
  const uri = (p) => pathToFileURL(p).href.replace(/\/$/, "");
  const [old, now] = [uri(from), uri(to)];
  try {
    const lines = readFileSync5(file, "utf8").split("\n");
    const moved = lines.map((l) => l === old ? `${now} ${DRIVE}` : l.startsWith(`${old} `) ? now + l.slice(old.length) : l);
    if (moved.some((l, i) => l !== lines[i]))
      writeFileSync6(file, moved.join("\n"));
  } catch {
  }
}

// src/relocate.ts
import { createHash, randomUUID as randomUUID2 } from "node:crypto";
import { chmodSync, existsSync as existsSync7, mkdirSync as mkdirSync10, readlinkSync as readlinkSync3, renameSync as renameSync8, rmdirSync as rmdirSync4, rmSync as rmSync7, symlinkSync, utimesSync } from "node:fs";
import { open as open4 } from "node:fs/promises";
import { basename as basename8, dirname as dirname11, join as join11 } from "node:path";
var MoveCancelled = class extends Error {
};
var CHUNK = 4 * 1024 * 1024;
var JOURNAL = "library_moving";
var OLD_COPY = "library_old_copy";
async function moveLibrary(o) {
  const { store, plan, progress } = o;
  const from = realPath(o.from);
  const to = realPath(plan.path);
  const id = readMarker(from);
  if (!id || !sameId(id, store.getMeta("library_id")))
    throw new DriveUnavailable();
  const stop = () => {
    if (progress.cancelling)
      throw new MoveCancelled("cancelled");
  };
  const step = (phase, canCancel = true) => {
    progress.phase = phase;
    progress.canCancel = canCancel;
    o.onProgress();
  };
  stop();
  if (!o.forceCopy && canBeRenamed(from, dirname11(to))) {
    step("switching", false);
    store.setMeta(JOURNAL, JSON.stringify({ from: o.from, to: plan.path }));
    try {
      rename(from, to);
    } catch (e) {
      store.setMeta(JOURNAL, null);
      if (e.code !== "EXDEV")
        throw e;
    }
    if (store.getMeta(JOURNAL)) {
      await o.probe?.("renamed");
      try {
        for (const dir of /* @__PURE__ */ new Set([dirname11(from), dirname11(to)]))
          certainNow(dir);
        commitRename(store, o.paths, o.from, plan.path, id);
      } catch (e) {
        renameSync8(to, from);
        store.setMeta(JOURNAL, null);
        throw e;
      }
      return;
    }
  }
  const staging = join11(dirname11(to), `.${basename8(to)}.moving-${randomUUID2().slice(0, 8)}`);
  let placed = false;
  try {
    makeLibrary(staging, o.paths);
    const old = new Layout(from, tempDir(o.paths));
    const copied = await copyAll(old, staging, id, o, stop, step);
    stop();
    step("switching", false);
    await o.probe?.("before-place");
    writeMarker(staging, id, readEdition(from));
    rename(staging, to);
    placed = true;
    certainNow(dirname11(to));
    if (!sameId(readMarker(to), id))
      throw new DriveUnavailable("The new drive went away.");
    commitCopy(store, o.paths, old, o.from, plan.path, id, copied);
  } catch (e) {
    try {
      rmSync7(placed ? to : staging, { recursive: true, force: true });
    } catch {
    }
    throw e;
  }
}
function rename(folder, to) {
  if (isApart(to))
    rmdirSync4(to);
  renameSync8(folder, to);
}
async function copyAll(old, staging, id, o, stop, step) {
  const { progress } = o;
  const done = /* @__PURE__ */ new Map();
  for (let round = 0; ; round++) {
    const now = await list(old, new Items(o.store, old), id, stop);
    const todo = [];
    for (const [rel, e] of now) {
      const had = done.get(rel);
      if (!had || had.kind !== e.kind || e.kind !== "dir" && old.changed(had.stamp, e.stamp))
        todo.push(rel);
    }
    const gone = [...done.keys()].filter((rel) => !now.has(rel)).reverse();
    if (round > 0 && !todo.length && !gone.length)
      break;
    if (round >= 8)
      throw new Error(`Files in ${DRIVE} kept changing while it was being moved. Close the apps using them and try again.`);
    for (const rel of gone) {
      rmSync7(join11(staging, rel), { recursive: true, force: true });
      done.delete(rel);
    }
    step("copying");
    progress.doneBytes = 0;
    progress.totalBytes = todo.reduce((n, rel) => n + (now.get(rel).kind === "file" ? now.get(rel).stamp.size : 0), 0);
    const files = [];
    for (const rel of todo) {
      stop();
      const e = now.get(rel);
      const dest = join11(staging, rel);
      if (done.has(rel))
        rmSync7(dest, { recursive: true, force: true });
      done.delete(rel);
      if (e.kind === "dir")
        mkdirSync10(dest);
      else if (e.kind === "link")
        symlinkSync(readlinkSync3(join11(old.root, e.at)), dest);
      else {
        const hash = await copyFile2(old, dest, e, (n) => {
          stop();
          progress.doneBytes += n;
          o.onProgress();
        });
        if (hash === null)
          continue;
        e.hash = hash;
        files.push(rel);
      }
      done.set(rel, e);
      await o.probe?.(`copied:${rel}`);
    }
    step("checking");
    progress.doneBytes = 0;
    progress.totalBytes = files.reduce((n, rel) => n + done.get(rel).stamp.size, 0);
    for (const rel of files) {
      const hash = await hashFile(join11(staging, rel), (n) => {
        stop();
        progress.doneBytes += n;
        o.onProgress();
      });
      if (hash !== done.get(rel).hash)
        throw new Error(`\u201C${basename8(rel)}\u201D didn't copy correctly. The disk may be failing.`);
    }
    await o.probe?.("checked");
  }
  for (const [rel, e] of [...done].reverse()) {
    if (e.kind !== "dir")
      continue;
    dress(join11(staging, rel), e);
    await certain(join11(staging, rel));
  }
  await certain(staging);
  return done;
}
async function list(old, items, id, stop) {
  const found2 = /* @__PURE__ */ new Map();
  if (!sameId(readMarker(old.root), id))
    throw new DriveUnavailable();
  const folders = /* @__PURE__ */ new Map([["", { id: null, names: [] }]]);
  await walk(old.root, (rel, st) => {
    const kind = st.isDirectory() ? "dir" : st.isFile() ? "file" : st.isSymbolicLink() ? "link" : null;
    if (!kind)
      return;
    const [at, path] = [rel.join("/"), join11(old.root, ...rel)];
    const folder = folders.get(rel.slice(0, -1).join("/"));
    const item = folder.id === void 0 ? null : items.at(folder.id, path);
    const names = [...folder.names, item ? sanitize(item.name) : rel.at(-1)];
    if (kind === "dir")
      folders.set(at, { id: item?.id, names });
    found2.set(names.join("/"), { at, kind, mode: st.mode & 4095, stamp: old.stampFrom(st, path) });
  }, stop);
  if (!sameId(readMarker(old.root), id))
    throw new DriveUnavailable();
  return found2;
}
function dress(path, e) {
  try {
    chmodSync(path, e.mode);
  } catch {
  }
  try {
    utimesSync(path, Date.now() / 1e3, e.stamp.mtimeMs / 1e3);
  } catch {
  }
}
async function pump(from, hash, each) {
  const buf = Buffer.allocUnsafe(CHUNK);
  let total = 0;
  for (; ; ) {
    const { bytesRead } = await from.read(buf, 0, CHUNK, null);
    if (!bytesRead)
      return total;
    total += bytesRead;
    const part = buf.subarray(0, bytesRead);
    hash.update(part);
    await each(part);
  }
}
async function copyFile2(old, dest, e, onBytes) {
  const src = join11(old.root, e.at);
  let input;
  try {
    input = await open4(src, "r");
  } catch (err) {
    if (err.code === "ENOENT")
      return null;
    throw err;
  }
  const hash = createHash("sha256");
  try {
    const output2 = await open4(dest, "wx");
    try {
      await pump(input, hash, async (part) => {
        for (let at = 0; at < part.length; )
          at += (await output2.write(part, at, part.length - at)).bytesWritten;
        onBytes(part.length);
      });
    } finally {
      await output2.close();
    }
  } finally {
    await input.close();
  }
  if (old.changed(e.stamp, old.stamp(src))) {
    rmSync7(dest, { force: true });
    return null;
  }
  dress(dest, e);
  await certain(dest);
  return hash.digest("hex");
}
async function hashFile(path, onBytes) {
  const f = await open4(path, "r");
  const hash = createHash("sha256");
  try {
    await pump(f, hash, (part) => onBytes(part.length));
  } finally {
    await f.close();
  }
  return hash.digest("hex");
}
function commitRename(store, paths2, from, to, id) {
  store.transaction(() => {
    rememberLocation(store, paths2, to, id);
    store.setMeta(JOURNAL, null);
  });
  saveSettings(store, paths2);
}
function carryHalfUpload(store, nodeId, stamp2, same) {
  const half = store.halfUpload(nodeId);
  if (!half)
    return;
  if (stamp2 && same(half))
    store.setHalfUpload({ ...half, stamp: stamp2 });
  else
    store.clearHalfUpload(nodeId);
}
function commitCopy(store, paths2, old, from, to, id, copied) {
  const layout = new Layout(to, tempDir(paths2));
  const mirror = diskPaths(store);
  const byInode = /* @__PURE__ */ new Map();
  for (const [rel, e] of copied)
    if (e.kind === "file" && e.stamp.ino)
      byInode.set(e.stamp.ino, rel);
  store.transaction(() => {
    for (const [rel, n] of mirror) {
      if (n.kind !== "file" || !n.isLocal)
        continue;
      const e = copied.get(rel);
      const stamp2 = layout.stamp(join11(to, rel));
      if (e?.kind === "file") {
        if (!stamp2)
          throw new DriveUnavailable("The new drive went away.");
        store.setLocal(n.id, { versionId: n.localVersionId, isLocal: true, isDirty: n.isDirty || old.changed(n.local, e.stamp), stamp: stamp2 });
        carryHalfUpload(store, n.id, stamp2, (half) => !old.changed(half.stamp, e.stamp));
        continue;
      }
      if (!e && stamp2 && !old.changed(n.local, stamp2))
        continue;
      store.clearHalfUpload(n.id);
      const moved = n.local ? byInode.get(n.local.ino) : void 0;
      const now = moved !== void 0 && !mirror.has(moved) ? layout.stamp(join11(to, moved)) : null;
      if (now?.ino)
        store.setLocal(n.id, { versionId: n.localVersionId, isLocal: true, isDirty: n.isDirty, stamp: now });
      else
        store.setLocal(n.id, { versionId: null, isLocal: false, isDirty: false, stamp: null });
    }
    store.forgetFolders();
    rememberLocation(store, paths2, to, id);
    store.setMeta(OLD_COPY, from);
  });
  saveSettings(store, paths2);
}
function startAt(store, paths2, plan) {
  const to = plan.path;
  const id = plan.action === "use" ? readMarker(to) : randomUUID2();
  const mirror = diskPaths(store);
  if (plan.action !== "use") {
    try {
      makeLibrary(to, paths2);
      writeMarker(to, id);
    } catch (e) {
      rmSync7(to, { recursive: true, force: true });
      throw e;
    }
  }
  const layout = new Layout(to, tempDir(paths2));
  store.transaction(() => {
    for (const [rel, n] of mirror) {
      if (n.kind !== "file")
        continue;
      const st = layout.stamp(join11(to, rel));
      const differs = (was) => layout.changed({ ...was, ino: 0 }, st);
      const edited = !!st && !!n.local && differs(n.local);
      const older = edited && st.mtimeMs <= n.local.mtimeMs;
      if (plan.action === "use" && st && n.isLocal && n.local && !older) {
        store.setLocal(n.id, { versionId: n.localVersionId, isLocal: true, isDirty: n.isDirty || edited, stamp: st });
        carryHalfUpload(store, n.id, st, (half) => !differs(half.stamp));
        continue;
      }
      store.setLocal(n.id, { versionId: null, isLocal: false, isDirty: false, stamp: null });
      store.clearHalfUpload(n.id);
    }
    store.forgetFolders();
    rememberLocation(store, paths2, to, id);
  });
  saveSettings(store, paths2);
}
function recoverMove(store, paths2) {
  const raw = store.getMeta(JOURNAL);
  if (!raw)
    return;
  const { from, to } = JSON.parse(raw);
  const id = store.getMeta("library_id");
  if (id && !sameId(readMarker(from), id) && sameId(readMarker(to), id))
    commitRename(store, paths2, from, to, id);
  else if (sameId(readMarker(from), id))
    store.setMeta(JOURNAL, null);
}
var intoTrash = (paths2) => async (path) => {
  const trash = new Trash(paths2.trash);
  if (!await trash.take(path))
    throw new Error("there is no Trash for it");
  await trash.settle();
};
async function retireOldCopy(store, root, throwAway) {
  const old = store.getMeta(OLD_COPY);
  if (!old)
    return null;
  const id = store.getMeta("library_id");
  if (!sameId(readMarker(root), id))
    return null;
  const real = realPath(old);
  if (real === realPath(root) || !sameId(readMarker(real), id)) {
    if (existsSync7(dirname11(real)) && !existsSync7(real))
      store.setMeta(OLD_COPY, null);
    return null;
  }
  store.setMeta(OLD_COPY, null);
  try {
    removeMarker(real);
  } catch {
    return old;
  }
  try {
    await throwAway(real);
    return null;
  } catch {
    try {
      rmdirSync4(real);
      return null;
    } catch {
      return old;
    }
  }
}

// src/preview.ts
import { createHash as createHash2 } from "node:crypto";
import { existsSync as existsSync8, mkdirSync as mkdirSync11, readFileSync as readFileSync6, renameSync as renameSync9, writeFileSync as writeFileSync7 } from "node:fs";
import { createRequire as createRequire3 } from "node:module";
import { extname, join as join12 } from "node:path";
var require2 = createRequire3(import.meta.url);
var needsConversion = (name) => [".heic", ".heif"].includes(extname(name).toLowerCase());
var Previews = class {
  dir;
  chain = Promise.resolve();
  constructor(dir) {
    this.dir = dir;
  }
  jpegFor(path, stamp2) {
    const key3 = createHash2("sha256").update(`${path}\0${stamp2.size}\0${stamp2.mtimeMs}`).digest("hex").slice(0, 32);
    const out = join12(this.dir, `${key3}.jpg`);
    if (existsSync8(out))
      return Promise.resolve(out);
    const job = this.chain.then(async () => {
      if (existsSync8(out))
        return out;
      const convert = require2("heic-convert");
      const jpeg = await convert({ buffer: readFileSync6(path), format: "JPEG", quality: 0.85 });
      mkdirSync11(this.dir, { recursive: true });
      writeFileSync7(`${out}.tmp`, Buffer.from(jpeg));
      renameSync9(`${out}.tmp`, out);
      return out;
    });
    this.chain = job.catch(() => void 0);
    return job;
  }
};

// src/stream.ts
import { createHmac, randomBytes as randomBytes2, timingSafeEqual } from "node:crypto";
import { existsSync as existsSync9, readFileSync as readFileSync7 } from "node:fs";
import { pipeline as pipeline2 } from "node:stream";
import { setTimeout as wait } from "node:timers/promises";
function partOf(range, size) {
  const [, from = "", to = ""] = /^bytes=(\d*)-(\d*)$/.exec(range ?? "") ?? [];
  if (!(from || to) || !size || from && to && Number(to) < Number(from))
    return null;
  const start = from ? Number(from) : Math.max(0, size - Number(to));
  if (start >= size)
    return "none";
  return { start, end: from && to ? Math.min(Number(to), size - 1) : size - 1 };
}
function sendBytes(req, res, size, headers, read2) {
  const part = partOf(req.headers.range, size);
  if (part === "none")
    return res.writeHead(416, { ...headers, "content-range": `bytes */${size}` }).end();
  const { start, end } = part ?? { start: 0, end: size - 1 };
  const which = part && { "content-range": `bytes ${start}-${end}/${size}` };
  res.writeHead(part ? 206 : 200, { ...headers, "accept-ranges": "bytes", "content-length": end - start + 1, ...which });
  if (req.method === "HEAD" || !size)
    return res.end();
  const gone = new AbortController();
  res.on("close", () => gone.abort());
  pipeline2(read2({ start, end }, gone.signal), res, () => {
  });
}
var FIRST_BYTES = 256 * 1024;
async function* fromStorage(ask, known, { start, end }, gone, unread = () => 0) {
  let at = start;
  let { chunks } = known;
  const next = () => chunks.find((c) => at >= c.offset && at < c.offset + c.sizeBytes);
  const ahead = async () => {
    for (let ms = 2; ; ms = Math.min(ms * 2, 250)) {
      const left = unread();
      const most = Math.max(FIRST_BYTES, Math.floor((at - start - left) / 2));
      if (left <= most / 2)
        return most;
      await wait(ms, null, { signal: gone });
    }
  };
  for (let attempt = 1; at <= end; ) {
    try {
      const step = await ahead();
      if (!next())
        ({ chunks } = await ask(at));
      const piece = next();
      if (!piece)
        throw new ApiError(502, `the server didn't say where byte ${at} is`);
      const last = Math.min(end, piece.offset + piece.sizeBytes - 1, at + step - 1);
      const res = await fetch(piece.downloadUrl, { headers: { range: `bytes=${at - piece.offset}-${last - piece.offset}` }, signal: within(TIMEOUT_MS, gone) });
      if (!res.ok)
        throw new ApiError(502, `storage refused chunk ${piece.idx}: ${res.status}`);
      let before2 = res.status === 206 ? 0 : at - piece.offset;
      for await (const bytes of res.body ?? []) {
        const wanted = Buffer.from(bytes.buffer, bytes.byteOffset, bytes.byteLength).subarray(before2, before2 + last - at + 1);
        before2 = Math.max(0, before2 - bytes.byteLength);
        if (!wanted.length)
          continue;
        at += wanted.length;
        attempt = 1;
        yield wanted;
        if (at > last)
          break;
      }
      if (at <= last)
        throw new ApiError(502, `storage stopped in the middle of chunk ${piece.idx}`);
    } catch (e) {
      if (gone.aborted || attempt === CHUNK_TRIES || isApiError(e) && e.status < 500)
        throw e;
      await pause(attempt++);
      chunks = [];
    }
  }
}
var DAY2 = 24 * 60 * 60 * 1e3;
var Links = class {
  key = randomBytes2(32);
  pathTo({ id, versionId, prefer }, name, now = Date.now()) {
    const what = [id, versionId, prefer, (Math.floor(now / DAY2) + 2) * DAY2].join("/");
    return `/link/${this.code(what)}/${what}/${encodeURIComponent(name)}`;
  }
  read(path, now = Date.now()) {
    const [, code, what, id, versionId, prefer, until] = /^\/link\/([^/]+)\/(([^/]+)\/([^/]+)\/(original|proxy)\/(\d+))\/[^/]*$/.exec(path) ?? [];
    if (!code || Number(until) < now)
      return null;
    const [is, ours] = [code, this.code(what)].map((c) => Buffer.from(c));
    return is.length === ours.length && timingSafeEqual(is, ours) ? { id, versionId, prefer } : null;
  }
  code(what) {
    return createHmac("sha256", this.key).update(what).digest("base64url");
  }
};
function endsOf({ remotePort, localPort }) {
  const port = (n = 0) => n.toString(16).toUpperCase().padStart(4, "0");
  return [[remotePort, localPort], [localPort, remotePort]].map(([from, to]) => {
    for (const [table, address] of [["tcp", "0100007F"], ["tcp6", "0000000000000000FFFF00000100007F"]]) {
      if (!existsSync9(`/proc/net/${table}`))
        continue;
      const line = readFileSync7(`/proc/net/${table}`, "utf8").split("\n").find((l) => l.includes(` ${address}:${port(from)} ${address}:${port(to)} `));
      if (!line)
        continue;
      const [, , , , waiting, , , uid] = line.trim().split(/\s+/);
      const [out, inside2] = waiting.split(":").map((n) => parseInt(n, 16));
      return { uid: Number(uid), out, inside: inside2 };
    }
    return null;
  });
}
function isOurs(ends) {
  return process.platform !== "linux" || endsOf(ends)[0]?.uid === process.getuid();
}
function unreadBy(ends) {
  if (process.platform !== "linux")
    return 0;
  const [theirs, ours] = endsOf(ends);
  return (theirs?.inside ?? 0) + (ours?.out ?? 0);
}

// src/tell.ts
import { spawn } from "node:child_process";
import { existsSync as existsSync10, readFileSync as readFileSync8 } from "node:fs";
import { basename as basename9, dirname as dirname12 } from "node:path";
import { pathToFileURL as pathToFileURL2 } from "node:url";
var quoted = (name = "") => {
  const all = [...name];
  return `\u201C${all.length > 40 ? `${all.slice(0, 20).join("")}\u2026${all.slice(-19).join("")}` : name}\u201D`;
};
var list2 = (words) => words.length < 2 ? words.join() : `${words.slice(0, -1).join(", ")} and ${words.at(-1)}`;
var SAYS = {
  kept: ({ name }, n) => [
    "Both versions are kept",
    n === 1 ? `${quoted(name)} was changed on another device, too. Yours now has \u201Cconflict\u201D in its name.` : `${n} files were changed on other devices, too. Yours now have \u201Cconflict\u201D in their names.`
  ],
  stays: ({ name }, n) => n === 1 ? ["Deleted on another device", `${quoted(name)} was changed here, so yours stays. It now has \u201Cdeleted on server\u201D in its name.`] : ["Deleted on other devices", `${n} files were changed here, so yours stay. They now have \u201Cdeleted on server\u201D in their names.`],
  isOpen: ({ name, more }, n) => n === 1 ? ["Open on another device", `${quoted(name)} is open on ${more}. What you changed here goes to your Drive once it is closed there.`] : ["Open on other devices", `${n} files are open there. What you changed here goes to your Drive once they are closed.`],
  location: ({ name }, n) => n === 1 ? ["A main folder is back", `${quoted(name)} belongs to all your devices. To delete it on all of them, delete it in ${WINDOW}.`] : [`${n} main folders are back`, `They belong to all your devices. To delete one on all of them, delete it in ${WINDOW}.`],
  changed: ({ name }, n) => n === 1 ? ["A file comes back", `${quoted(name)} was deleted here, but another device had changed it. That version is kept.`] : [`${n} files come back`, "They were deleted here, but other devices had changed them. Those versions are kept."],
  inIt: ({ name }, n) => [
    "Not all of it is gone",
    n === 1 ? `${quoted(name)} was deleted here, but another device had changed something in it. That is kept.` : `${n} folders were deleted here, but other devices had changed something in them. That is kept.`
  ],
  loose: ({ name }, n) => [
    "Not in your Drive",
    n === 1 ? `${quoted(name)} lies beside your main folders. Put it into one of them, and it goes to all your devices.` : `${n} files lie beside your main folders. Put them into one of those, and they go to all your devices.`
  ],
  noRoom: ({ name, more }) => name === "1" ? ["1 file doesn't fit here", `It stays in your Drive (${more}), and comes when there is room. Click to choose what stays here.`] : [`${name} files don't fit here`, `They stay in your Drive (${more}), and come when there is room. Click to choose what stays here.`],
  breaking: ({ name }) => [
    "A disk may be breaking",
    name ? `${quoted(name)} has errors, and files on it can get lost. What has gone up to your Drive is safe. Use another disk soon.` : "The disk in this computer has errors, and files on it can get lost. What has gone up to your Drive is safe. Copy the rest soon."
  ],
  anotherServer: () => [
    "Your Drive was set up again",
    "Or it was put back from an older copy. Everything on this computer is still here, and what is missing there goes up again."
  ],
  signedOut: () => ["This computer was signed out", "What it has of your Drive is still here, but nothing new comes or goes. Click to sign in again."],
  asks: ({ name, more }, n, all) => [
    "A place on your Drive?",
    n === 1 ? `${name} asks for one, on ${quoted(more)}. Click to say yes or no.` : `${list2([...all.slice(0, 3).map((i) => i.name), ...n > 3 ? [`${n - 3} more`] : []])} ask for one. Click to say yes or no.`
  ],
  yes: () => ["Your Drive is ready", "The owner said yes, and your account is there. Click to have a look."],
  no: ({ name }) => ["The owner said no", `There is no account for ${name}. Talk to the owner of the Drive, and then ask once more.`],
  over: ({ name }) => ["Nobody has answered", `There is no account for ${name} yet. Talk to the owner of the Drive, and then ask once more.`],
  failed: () => ["The owner said yes", "Your account is there, but this computer couldn't sign in by itself. Click to sign in with your password."],
  moved: ({ name }) => ["Your Drive has moved", `It is on ${name ? quoted(name) : "this computer's own disk"} now. All of it has arrived, and it goes on syncing there.`],
  notMoved: ({ more }) => ["Your Drive couldn't be moved", `${more} It is still where it was, and nothing was changed.`],
  oldCopy: () => ["An old copy is still there", "Your Drive has moved, but the folder where it was couldn't go to the Trash. It doesn't sync any more, so you can delete it."]
};
var SEVERAL = ["kept", "stays", "isOpen", "location", "changed", "inIt", "loose", "asks"];
var DAY3 = 864e5;
var QUIET_MS = { signedOut: DAY3, breaking: DAY3, noRoom: 7 * DAY3 };
var LONGEST_MS = 30 * DAY3;
var SHOW = "busctl --user call org.freedesktop.FileManager1 /org/freedesktop/FileManager1 org.freedesktop.FileManager1 ShowItems ass 1".split(" ");
var ICON = DRIVE.toLowerCase().replaceAll(" ", "-");
var Tell = class {
  o;
  open = /* @__PURE__ */ new Map();
  told = {};
  ended = false;
  constructor(o) {
    this.o = o;
    try {
      if (existsSync10(o.file))
        this.told = JSON.parse(readFileSync8(o.file, "utf8"));
    } catch {
    }
  }
  get isWaiting() {
    return this.open.size > 0;
  }
  hear(e) {
    if (e.type === "conflict")
      this.say("kept", { name: basename9(e.path), path: e.copy });
    if (e.type === "preserved")
      this.say("stays", { name: e.was, path: e.path });
    if (e.type === "waiting")
      this.say("isOpen", { name: basename9(e.path), path: e.path, more: e.holder });
    if (e.type === "outside" && e.back)
      this.say(e.back.why, { name: basename9(e.back.path), path: e.back.path });
    if (e.type === "skipped" && e.reason === NEVER.loose)
      this.say("loose", { name: basename9(e.path), path: e.path, mark: `loose:${e.path}` });
    if (e.type === "noRoom")
      this.say("noRoom", { name: String(e.files), more: gb(e.bytes), mark: "noRoom" });
    if (e.type === "breaking")
      this.say("breaking", { name: e.disk ?? "", mark: `breaking:${e.disk ?? ""}` });
    if (e.type === "merged")
      this.say("anotherServer", {});
  }
  see({ connected, mustSignIn, asks, noRoom }) {
    if (mustSignIn)
      this.say("signedOut", { mark: "signedOut" });
    else
      this.withdraw("signedOut");
    if (connected && !mustSignIn)
      this.forget("signedOut");
    if (!noRoom)
      this.withdraw("noRoom");
    const waiting = new Map(asks.flatMap((a) => a.account ? [[`ask:${a.id}`, { name: a.account.email, more: a.device.name }]] : []));
    const said = this.open.get("asks");
    if (said) {
      for (const { mark } of said.items)
        if (!waiting.has(mark))
          this.forget(mark);
      said.items = said.items.filter((i) => waiting.has(i.mark));
      if (!said.items.length)
        this.withdraw("asks");
    }
    for (const [mark, who] of waiting)
      this.say("asks", { ...who, mark });
  }
  say(kind, item) {
    if (this.ended || this.wasSaid(kind, item))
      return;
    const said = this.open.get(kind) ?? { items: [], timer: null, child: null, times: 0, fails: 0 };
    if (item.mark && said.items.some((i) => i.mark === item.mark))
      return;
    said.items = SEVERAL.includes(kind) ? [...said.items.filter((i) => !item.path || i.path !== item.path), item] : [item];
    this.open.set(kind, said);
    said.timer ??= setTimeout(() => this.show(kind, said), Math.min((this.o.gatherMs ?? 2e3) * 4 ** said.times, 5 * 6e4));
  }
  withdraw(kind) {
    const said = this.open.get(kind);
    if (!said)
      return;
    this.open.delete(kind);
    if (said.timer)
      clearTimeout(said.timer);
    this.close(said);
  }
  end() {
    this.ended = true;
    for (const kind of [...this.open.keys()])
      this.withdraw(kind);
  }
  close(said) {
    const { child } = said;
    said.child = null;
    child?.kill("SIGINT");
  }
  show(kind, said) {
    said.timer = null;
    said.times++;
    this.close(said);
    const items = said.items;
    const last = items.at(-1);
    const [title, text] = SAYS[kind](last, items.length, items);
    const child = spawn("notify-send", ["--print-id", `--app-name=${DRIVE}`, `--icon=${ICON}`, "--action=default=Show it", "--", plain(title), marked(plain(text))], {
      stdio: ["ignore", "pipe", "ignore"]
    });
    said.child = child;
    let out = "";
    const hasCome = () => Number(out.split("\n")[0]) > 0;
    child.on("error", () => {
    });
    child.stdout.setEncoding("utf8").on("data", (d) => {
      out += d;
      if (said.child !== child || !hasCome())
        return;
      said.fails = 0;
      this.remember(items);
    });
    child.on("close", () => {
      if (said.child !== child)
        return;
      said.child = null;
      if (!hasCome())
        return this.again(kind, said);
      said.items = said.items.filter((i) => !items.includes(i));
      said.times = 0;
      if (!said.items.length)
        this.open.delete(kind);
      if (out.split("\n")[1] === "default")
        this.go(last);
    });
  }
  again(kind, said) {
    said.times = 0;
    if (!said.fails)
      this.o.log(`nobody is there to show a notification (${kind}): it comes later`);
    said.timer ??= setTimeout(() => this.show(kind, said), Math.min((this.o.againMs ?? 15e3) * 2 ** said.fails++, 10 * 6e4));
  }
  go({ path }) {
    let there = path;
    while (there && !existsSync10(there))
      there = dirname12(there);
    const [program, ...words] = there ? [...SHOW, pathToFileURL2(there).href, ""] : this.o.page;
    spawn(program, words, { stdio: "ignore" }).on("error", (e) => this.o.log(`can't show what the notification was about: ${e.message}`));
  }
  wasSaid(kind, { mark }) {
    const at = mark && this.told[mark];
    return !!at && age(at) < (QUIET_MS[kind] ?? LONGEST_MS);
  }
  remember(items) {
    const now = (/* @__PURE__ */ new Date()).toISOString();
    const marks = items.flatMap((i) => i.mark ? [[i.mark, now]] : []);
    if (marks.length)
      this.record({ ...this.told, ...Object.fromEntries(marks) });
  }
  forget(mark) {
    if (!(mark in this.told))
      return;
    const { [mark]: _, ...rest } = this.told;
    this.record(rest);
  }
  record(told) {
    this.told = Object.fromEntries(Object.entries(told).filter(([, at]) => age(at) < LONGEST_MS));
    try {
      saveFile(this.o.file, this.told);
    } catch (e) {
      this.o.log(`can't put on record what was said: ${String(e)}`);
    }
  }
};
var age = (at) => Math.abs(Date.now() - Date.parse(at));
var plain = (text) => text.replace(/\p{Cc}+/gu, " ");
var marked = (text) => text.replaceAll("\\", "\\\\").replaceAll("&", "&amp;").replaceAll("<", "&lt;").replaceAll(">", "&gt;");

// src/control.ts
var controlFile = (p) => join13(p.runtime, "control.json");
async function running(p, patienceMs = 1e3) {
  try {
    const { url, token } = JSON.parse(readFileSync9(controlFile(p), "utf8"));
    const headers = { authorization: `Bearer ${token}`, "content-type": "application/json" };
    return (await fetch(`${url}/status`, { headers, signal: AbortSignal.timeout(patienceMs) })).ok ? { url, headers } : null;
  } catch {
    return null;
  }
}
var MIME = {
  ".jpg": "image/jpeg",
  ".jpeg": "image/jpeg",
  ".png": "image/png",
  ".gif": "image/gif",
  ".webp": "image/webp",
  ".svg": "image/svg+xml",
  ".heic": "image/heic",
  ".heif": "image/heif",
  ".avif": "image/avif",
  ".bmp": "image/bmp",
  ".mp4": "video/mp4",
  ".m4v": "video/mp4",
  ".mov": "video/quicktime",
  ".webm": "video/webm",
  ".mkv": "video/x-matroska",
  ".mp3": "audio/mpeg",
  ".m4a": "audio/mp4",
  ".wav": "audio/wav",
  ".flac": "audio/flac",
  ".ogg": "audio/ogg",
  ".pdf": "application/pdf",
  ".txt": "text/plain; charset=utf-8",
  ".md": "text/markdown; charset=utf-8",
  ".fountain": "text/plain; charset=utf-8",
  ".json": "application/json",
  ".csv": "text/csv; charset=utf-8"
};
var typeOf = (name) => MIME[extname2(name).toLowerCase()] ?? "application/octet-stream";
var Service = class {
  paths;
  opts;
  server = null;
  daemon = null;
  clients = /* @__PURE__ */ new Set();
  changedTimer = null;
  token = randomBytes3(24).toString("hex");
  links = new Links();
  previews;
  asking;
  alone;
  tell;
  idleTimer = null;
  heardAt = performance.now();
  port = 0;
  constructor(paths2, opts = {}) {
    this.paths = paths2;
    this.opts = opts;
    this.alone = new Alone(lockFile(paths2));
    this.previews = new Previews(join13(paths2.state, "previews"));
    this.tell = opts.notify?.length ? new Tell({ page: opts.notify, file: toldFile(paths2), log: (line) => this.log(line) }) : null;
    this.asking = new Asking(askFile(paths2), {
      signIn: (session, choose) => this.beSignedIn(session, choose),
      changed: () => this.broadcast("status", this.status()),
      answered: (email, state) => this.tell?.say(state, { name: email }),
      log: (line) => this.log(line),
      everyMs: opts.askMs
    });
  }
  log(line) {
    (this.opts.log ?? ((l) => console.log(l)))(line);
  }
  async start() {
    mkdirSync12(this.paths.state, { recursive: true, mode: 448 });
    await this.alone.take(async () => await running(this.paths) !== null);
    if (existsSync11(storeFile(this.paths))) {
      this.withStore((store) => {
        recoverMove(store, this.paths);
        if (store.getMeta("library_id"))
          saveSettings(store, this.paths);
      });
    }
    const started = this.startDaemonIfSignedIn();
    await this.asking.resume();
    this.server = createServer((req, res) => {
      this.handle(req, res).catch((e) => this.fail(res, 500, e instanceof Error ? e.message : String(e)));
    });
    await new Promise((resolve5) => this.server.listen(this.opts.port ?? 0, "127.0.0.1", resolve5));
    this.port = this.server.address().port;
    mkdirSync12(this.paths.runtime, { recursive: true, mode: 448 });
    const file = controlFile(this.paths);
    writeFileSync8(`${file}.tmp`, JSON.stringify({ url: `http://127.0.0.1:${this.port}`, token: this.token, pid: process.pid }) + "\n", { mode: 384 });
    renameSync10(`${file}.tmp`, file);
    this.log(`control: http://127.0.0.1:${this.port}`);
    const { idle } = this.opts;
    if (idle)
      this.idleTimer = setInterval(() => this.isIdleFor(idle.afterMs) && idle.end(), Math.min(idle.afterMs / 4, 3e4));
    void started.then(() => this.retireOldCopy());
  }
  isIdleFor(ms) {
    const isAsking = ["waiting", "away"].includes(this.asking.status?.state ?? "");
    return !this.daemon && !this.moving && !isAsking && !this.tell?.isWaiting && !this.clients.size && performance.now() - this.heardAt >= ms;
  }
  ending = null;
  stop() {
    return this.ending ??= this.end();
  }
  async end() {
    if (this.idleTimer)
      clearInterval(this.idleTimer);
    const closed = new Promise((done) => this.server ? this.server.close(() => done()) : done());
    this.asking.end();
    this.tell?.end();
    if (this.moving) {
      if (this.moving.progress.canCancel)
        this.moving.progress.cancelling = true;
      await this.moving.done;
    }
    await this.signingIn;
    for (const c of this.clients)
      c.end();
    this.clients.clear();
    await this.daemon?.stop();
    this.daemon = null;
    this.server?.closeAllConnections();
    await closed;
    this.alone.letGo();
  }
  startDaemonIfSignedIn(rebuild = true) {
    const session = loadSession(sessionFile(this.paths));
    if (!session || this.daemon)
      return Promise.resolve();
    try {
      this.withStore((store) => takeRecords(store, this.paths, session));
    } catch (e) {
      if (!(e instanceof SignInError))
        throw e;
      this.log(`signed out: ${e.message}`);
      signOut(this.paths);
      return Promise.resolve();
    }
    const daemon = new Daemon(this.paths, session, { quietMs: this.opts.quietMs, watchMs: this.opts.watchMs, log: this.opts.log });
    daemon.engine.on("event", (e) => this.onEngineEvent(e));
    daemon.engine.on("listed", () => this.hasChanged());
    daemon.onStatus = () => this.daemon === daemon && this.statusChanged();
    this.daemon = daemon;
    const started = daemon.start(rebuild).catch((e) => this.log(`error: ${e instanceof Error ? e.message : String(e)}`));
    if (this.opts.bookmark && daemon.library.there())
      this.addBookmark(daemon.library.root);
    return started;
  }
  statusChanged() {
    const status2 = this.status();
    this.broadcast("status", status2);
    this.tell?.see(status2);
  }
  addBookmark(root) {
    try {
      addFilesBookmark({ ...this.paths, root });
    } catch (e) {
      this.log(`no entry in the sidebar: ${e instanceof Error ? e.message : String(e)}`);
    }
  }
  moving = null;
  withStore(fn) {
    if (this.daemon)
      return fn(this.daemon.store);
    mkdirSync12(this.paths.state, { recursive: true, mode: 448 });
    const store = new Store(storeFile(this.paths));
    const close = () => store.close();
    let out;
    try {
      out = fn(store);
    } catch (e) {
      close();
      throw e;
    }
    if (out instanceof Promise)
      return out.finally(close);
    close();
    return out;
  }
  library(store) {
    return new LibraryRoot(currentRoot(this.paths, store), defaultRoot(this.paths, store), store);
  }
  plan(path) {
    if (this.moving)
      throw new HttpError(409, `${DRIVE} is already being moved.`);
    return this.withStore((store) => {
      const library = this.library(store);
      const isThere = library.open();
      if (library.missing)
        throw new HttpError(400, `\u201C${basename10(library.missing)}\u201D in your Drive is on a disk that isn't connected. Connect it first.`);
      return planLocation(path, this.paths, store, isThere).catch((e) => {
        throw new HttpError(400, e instanceof Error ? e.message : String(e));
      });
    });
  }
  async changeLocation(path, action) {
    const plan = await this.plan(path);
    if (plan.action !== action)
      throw new HttpError(409, "Something changed while you were choosing. Please choose the folder again.");
    if (this.moving)
      throw new HttpError(409, `${DRIVE} is already being moved.`);
    const from = this.withStore((store) => currentRoot(this.paths, store));
    const progress = { from, to: plan.path, phase: "finishing", doneBytes: 0, totalBytes: 0, canCancel: plan.action === "move", cancelling: false };
    const moving = { progress, done: Promise.resolve() };
    this.moving = moving;
    moving.done = this.runChange(plan, from, progress).catch((e) => this.log(`error: ${String(e)}`));
    this.broadcast("status", this.status());
    return this.status();
  }
  async runChange(plan, from, progress) {
    let last = 0;
    const tell = () => {
      if (Date.now() - last < 200)
        return;
      last = Date.now();
      this.broadcast("status", this.status());
    };
    const began = performance.now();
    const isLate = () => performance.now() - began > (this.opts.lateMs ?? 1e4);
    let notice;
    try {
      await this.daemon?.stop(true);
      this.daemon = null;
      await this.withStore(async (store) => {
        if (plan.action === "move") {
          let phase = "";
          await moveLibrary({
            store,
            paths: this.paths,
            from,
            plan,
            progress,
            probe: this.opts.moveProbe,
            forceCopy: this.opts.forceCopy,
            onProgress: () => {
              if (progress.phase !== phase)
                last = 0;
              phase = progress.phase;
              tell();
            }
          });
        } else
          startAt(store, this.paths, plan);
      });
      if (this.opts.bookmark)
        moveFilesBookmark(from, plan.path);
      notice = { kind: "info", text: plan.action === "fresh" ? `${DRIVE} is now in ${plan.path}. Your files are downloading.` : `${DRIVE} is now in ${plan.path}.` };
      if (isLate())
        this.tell?.say("moved", { name: plan.drive ?? "" });
      this.log(`the Drive folder is now ${plan.path} (was ${from})`);
    } catch (e) {
      const why = e instanceof MoveCancelled ? null : e instanceof DriveUnavailable ? "A drive was disconnected." : diskMessage(e);
      notice = why === null ? { kind: "info", text: `The move was cancelled. ${DRIVE} is still in ${from}.` } : { kind: "error", text: `${DRIVE} couldn't be moved: ${why} It is still in ${from}, and nothing was changed.` };
      if (why !== null && isLate())
        this.tell?.say("notMoved", { more: why });
      this.log(`move to ${plan.path} stopped: ${why ?? "cancelled"}`);
    } finally {
      this.moving = null;
    }
    this.broadcast("notice", notice);
    const started = this.startDaemonIfSignedIn(false);
    this.broadcast("status", this.status());
    this.broadcast("changed", {});
    await started;
    await this.retireOldCopy();
  }
  async retireOldCopy() {
    if (!existsSync11(storeFile(this.paths)))
      return;
    const left = await this.withStore((store) => retireOldCopy(store, currentRoot(this.paths, store), this.opts.trash ?? intoTrash(this.paths)));
    if (!left)
      return;
    this.log(`the old copy could not be moved to the Trash: ${left}`);
    this.broadcast("notice", { kind: "info", text: `The old copy is still in ${left}. It no longer syncs; you can delete it.` });
    this.tell?.say("oldCopy", { path: left });
  }
  onEngineEvent(e) {
    if (e.type === "conflict")
      this.broadcast("notice", { kind: "conflict", text: `Both versions kept. Your copy is \u201C${e.copy.split("/").pop()}\u201D.` });
    if (e.type === "preserved")
      this.broadcast("notice", { kind: "preserved", text: `A file deleted elsewhere had unsaved changes here; it was kept as \u201C${e.path.split("/").pop()}\u201D.` });
    if (e.type === "waiting")
      this.broadcast("notice", { kind: "waiting", text: `\u201C${e.path.split("/").pop()}\u201D is open on ${e.holder}. It will upload when they close it.` });
    if (e.type === "error")
      this.broadcast("notice", { kind: "error", text: e.message });
    if (e.type === "outside")
      this.broadcast("notice", { kind: "info", text: `${e.what}.` });
    if (e.type === "noRoom")
      this.broadcast("notice", { kind: "info", text: `This disk is too full for ${e.files === 1 ? "1 more file" : `${e.files} more files`} (${gb(e.bytes)}). ${e.files === 1 ? "It stays" : "They stay"} in ${DRIVE} and ${e.files === 1 ? "comes" : "come"} when there is room.` });
    if (e.type === "breaking")
      this.broadcast("notice", { kind: "error", text: `${e.disk ? `\u201C${e.disk}\u201D` : "The disk in this computer"} has errors, and files on it can get lost. What has gone up to ${DRIVE} is safe.` });
    if (e.type === "merged")
      this.broadcast("notice", { kind: "info", text: "Your Drive server was set up again, or put back from an older copy. Everything on this computer was kept, and what is missing there goes up again." });
    if (e.type === "queued")
      this.broadcast("notice", { kind: "info", text: `${e.what}. The server will get it when it's reachable.` });
    if (e.type === "sent")
      this.broadcast("notice", { kind: "info", text: e.count === 1 ? "1 change made while offline was sent." : `${e.count} changes made while offline were sent.` });
    this.tell?.hear(e);
    this.hasChanged();
  }
  hasChanged() {
    if (this.changedTimer)
      return;
    this.changedTimer = setTimeout(() => {
      this.changedTimer = null;
      this.broadcast("changed", {});
    }, 120);
  }
  broadcast(event, data) {
    const frame = `event: ${event}
data: ${JSON.stringify(data)}

`;
    for (const c of this.clients)
      c.write(frame);
  }
  send(res, status2, body) {
    res.writeHead(status2, { "content-type": "application/json", ...cors });
    res.end(JSON.stringify(body));
  }
  fail(res, status2, message) {
    if (!res.headersSent)
      this.send(res, status2, { error: message });
    else
      res.end();
  }
  async body(req) {
    const chunks = [];
    for await (const c of req)
      chunks.push(c);
    const text = Buffer.concat(chunks).toString("utf8");
    return text ? JSON.parse(text) : {};
  }
  status() {
    const session = loadSession(sessionFile(this.paths));
    const ask = this.asking.status;
    if (!this.daemon) {
      const location = this.withStore((store) => {
        const library = this.library(store);
        return locationState(library.root, defaultRoot(this.paths, store), library.there(), library.missing);
      });
      return {
        signedIn: !!this.moving && !!session,
        email: session?.email,
        ask,
        location,
        move: this.moving ? { ...this.moving.progress } : null,
        state: this.moving ? "moving" : "starting",
        server: session?.server ?? "",
        device: session?.deviceName ?? hostname2().split(".")[0],
        root: location.path,
        cursor: null,
        connected: false,
        mustSignIn: false,
        waitingToSettle: 0,
        waitingOnLease: [],
        pendingChanges: 0,
        recentConflicts: [],
        uploading: [],
        toSend: null,
        downloading: null,
        noRoom: null,
        leaving: null,
        mustChoose: this.withStore((store) => store.mustChoose),
        asks: [],
        lastError: null,
        updatedAt: (/* @__PURE__ */ new Date()).toISOString()
      };
    }
    return { ...this.daemon.currentStatus(), move: this.moving ? { ...this.moving.progress } : null, signedIn: true, email: session?.email, ask };
  }
  engineOrThrow() {
    if (this.moving)
      throw new HttpError(409, `${DRIVE} is being moved. Try again when it's done.`);
    if (!this.daemon)
      throw new HttpError(409, "Not signed in.");
    return this.daemon.engine;
  }
  async handle(req, res) {
    if (req.method === "OPTIONS") {
      res.writeHead(204, cors);
      return res.end();
    }
    const url = new URL(req.url ?? "/", "http://x");
    const isLink = ["GET", "HEAD"].includes(req.method) && url.pathname.startsWith("/link/");
    const auth = req.headers.authorization === `Bearer ${this.token}` || url.searchParams.get("token") === this.token;
    if (!auth && !isLink)
      return this.fail(res, 401, "Not allowed.");
    this.heardAt = performance.now();
    try {
      if (isLink)
        return await this.serveLink(req, res, url.pathname);
      switch (`${req.method} ${url.pathname}`) {
        case "GET /status":
          return this.send(res, 200, this.status());
        case "GET /items": {
          const parent = url.searchParams.get("parent") || null;
          return this.send(res, 200, this.engineOrThrow().list(parent));
        }
        case "GET /item": {
          const id = url.searchParams.get("id") ?? "";
          const engine = this.engineOrThrow();
          const item = engine.item(id);
          if (!item)
            throw new HttpError(404, "That item is gone.");
          return this.send(res, 200, { item, ancestry: engine.ancestry(id) });
        }
        case "GET /events": {
          res.writeHead(200, { "content-type": "text/event-stream", "cache-control": "no-cache", connection: "keep-alive", ...cors });
          res.write(`event: status
data: ${JSON.stringify(this.status())}

`);
          this.clients.add(res);
          const ping = setInterval(() => res.write(": ping\n\n"), 25e3);
          req.on("close", () => {
            clearInterval(ping);
            this.clients.delete(res);
          });
          return;
        }
        case "GET /file":
          return this.serveFile(req, res, url.searchParams.get("id") ?? "");
        case "GET /preview":
          return await this.servePreview(req, res, url.searchParams.get("id") ?? "");
        case "POST /location/check":
          return this.send(res, 200, await this.plan(String((await this.body(req)).path ?? "")));
        case "POST /location/change": {
          const b = await this.body(req);
          return this.send(res, 200, await this.changeLocation(String(b.path ?? ""), String(b.action ?? "")));
        }
        case "POST /location/cancel": {
          const p = this.moving?.progress;
          if (p?.canCancel)
            p.cancelling = true;
          this.broadcast("status", this.status());
          return this.send(res, 200, this.status());
        }
        case "GET /nearby": {
          const at = url.searchParams.get("at");
          return this.send(res, 200, at ? [await findDrive(at)].filter(Boolean) : await findDrives());
        }
        case "POST /login":
          return this.send(res, 200, await this.login(await this.body(req)));
        case "POST /logout": {
          if (this.moving)
            throw new HttpError(409, `${DRIVE} is being moved. Sign out when it's done.`);
          await this.daemon?.stop();
          this.daemon = null;
          signOut(this.paths);
          this.statusChanged();
          return this.send(res, 200, { ok: true });
        }
        case "POST /ask": {
          const { server, name, account, choose } = await this.body(req);
          if (!server || account && !(account.email && account.password))
            throw new HttpError(400, "It takes a server, and for an account an email and a password.");
          await this.asking.start({ server: String(server), name, account, choose });
          return this.send(res, 200, this.status());
        }
        case "POST /ask/stop":
          this.asking.stop();
          return this.send(res, 200, this.status());
        case "POST /asks/answer": {
          const { id, yes } = await this.body(req);
          if (typeof yes !== "boolean")
            throw new HttpError(400, "Say yes or no.");
          await this.fromServer(() => this.daemon.answer(String(id), yes));
          return this.send(res, 200, this.status());
        }
        case "GET /choice": {
          const parent = url.searchParams.get("in") || null;
          const engine = this.engineOrThrow();
          if (parent && engine.item(parent)?.kind !== "folder")
            throw new HttpError(404, "That folder is gone.");
          return this.send(res, 200, engine.toChooseFrom(parent));
        }
        case "GET /cover": {
          const id = url.searchParams.get("id") ?? "";
          const engine = this.engineOrThrow();
          if (engine.item(id)?.kind !== "folder")
            throw new HttpError(404, "That folder is gone.");
          return this.send(res, 200, { item: engine.cover(id) });
        }
        case "POST /choice": {
          const { everything, keep, keepsNew } = await this.body(req);
          const isValid = (everything === true || Array.isArray(keep) || typeof keepsNew === "boolean") && [void 0, true, false].includes(keepsNew);
          if (!isValid)
            throw new HttpError(400, "Say what this computer should keep.");
          return this.send(res, 200, await this.keeping(keep ?? [], (engine) => engine.choose({ everything: everything === true, keep, keepsNew })));
        }
        case "POST /keep": {
          const { ids = [], paths: paths2 = [], keep } = await this.body(req);
          if (!Array.isArray(ids) || !Array.isArray(paths2) || !(ids.length + paths2.length) || ![true, false, "here"].includes(keep))
            throw new HttpError(400, "Say what this computer should keep.");
          const engine = this.engineOrThrow();
          const all = ids.concat(paths2.map((path) => {
            const node = engine.nodeAtPath(String(path));
            if (!node)
              throw new HttpError(404, `\u201C${basename10(String(path))}\u201D isn't in ${DRIVE}.`);
            return node.id;
          }));
          return this.send(res, 200, await this.keeping(all, () => keep === "here" ? engine.keepWhatIsHere(all) : engine.keep(all, keep)));
        }
        case "GET /folder": {
          const [path, id] = ["path", "id"].map((name) => url.searchParams.get(name) || void 0);
          const folder = this.engineOrThrow().look({ path, id });
          if (!folder)
            throw new HttpError(404, "That folder is gone.");
          return this.send(res, 200, folder);
        }
        case "GET /about": {
          const path = url.searchParams.get("path");
          return this.send(res, 200, await this.about(path ? this.engineOrThrow().nodeAtPath(path)?.id ?? "" : url.searchParams.get("id") ?? ""));
        }
        case "POST /link": {
          const { id, prefer = "original" } = await this.body(req);
          if (!["original", "proxy"].includes(prefer))
            throw new HttpError(400, "There is only an original and a proxy.");
          this.engineOrThrow();
          const node = this.daemon.store.node(String(id));
          if (!node?.remoteVersionId)
            throw new HttpError(404, `That file isn't in ${DRIVE}.`);
          const linked = { id: node.id, versionId: node.remoteVersionId, prefer };
          await this.lookUp(linked, 0);
          return this.send(res, 200, { url: `http://127.0.0.1:${this.port}${this.links.pathTo(linked, node.name)}`, versionId: linked.versionId });
        }
        case "POST /folders": {
          const b = await this.body(req);
          return this.send(res, 200, await this.engineOrThrow().createFolder(b.parentId ?? null, String(b.name ?? "")));
        }
        case "POST /rename": {
          const b = await this.body(req);
          return this.send(res, 200, await this.engineOrThrow().rename(String(b.id), String(b.name ?? "")));
        }
        case "POST /move": {
          const b = await this.body(req);
          await this.engineOrThrow().move(b.ids ?? [], String(b.newParentId));
          return this.send(res, 200, { ok: true });
        }
        case "POST /delete": {
          const b = await this.body(req);
          const [engine, ids] = [this.engineOrThrow(), b.ids ?? []];
          if (b.emptied !== true)
            return this.send(res, 200, await engine.delete(ids, { isWhole: b.whole === true, seen: b.seen }));
          const stays = [];
          for (const id of ids)
            if (!await engine.deleteEmptied(id))
              stays.push(id);
          return this.send(res, 200, { keptAt: null, trashed: [], stays });
        }
        case "POST /trash": {
          const { paths: paths2 } = await this.body(req);
          if (!Array.isArray(paths2) || !paths2.length)
            throw new HttpError(400, "Say what is to go to the Trash.");
          return this.send(res, 200, await this.engineOrThrow().throwAway(paths2.map(String)));
        }
        case "POST /import": {
          const b = await this.body(req);
          return this.send(res, 200, await this.engineOrThrow().dropPaths(String(b.parentId), b.paths ?? []));
        }
        case "GET /search": {
          const under = url.searchParams.get("under") || null;
          return this.send(res, 200, this.engineOrThrow().search(url.searchParams.get("q") ?? "", under));
        }
        case "POST /export": {
          const b = await this.body(req);
          try {
            return this.send(res, 200, await this.engineOrThrow().exportTo(b.ids ?? [], String(b.dest ?? "")));
          } catch (e) {
            if (isApiError(e))
              throw e;
            throw new HttpError(400, e instanceof Error ? e.message : String(e));
          }
        }
        case "POST /write": {
          const b = await this.body(req);
          if (typeof b.text !== "string")
            throw new HttpError(400, "Nothing to save.");
          const engine = this.engineOrThrow();
          const { item, seen } = await engine.writeText(String(b.id), b.text, b.seen === void 0 ? engine.seenAs(String(b.id)) : stampOf(b.seen));
          return this.send(res, 200, { item, seen: tagOf(seen) });
        }
        case "POST /newfile": {
          const b = await this.body(req);
          try {
            return this.send(res, 200, await this.engineOrThrow().newTextFile(String(b.parentId), String(b.name ?? "")));
          } catch (e) {
            if (isApiError(e))
              throw e;
            throw new HttpError(400, e instanceof Error ? e.message : String(e));
          }
        }
        case "GET /external":
          return this.send(res, 200, externalDrives());
        case "GET /external/list": {
          const path = this.onDrive(url.searchParams.get("path") ?? "");
          try {
            return this.send(res, 200, listFolder(path));
          } catch {
            throw new HttpError(404, "That folder can't be read. Is the drive still plugged in?");
          }
        }
        case "GET /external/file": {
          const path = this.onDrive(url.searchParams.get("path") ?? "");
          return this.servePath(req, res, path, typeOf(path));
        }
        case "GET /linked": {
          const drives = await this.linkedDrives(true);
          return this.send(res, 200, drives.map((d) => ({ id: d.id, name: d.name, deviceName: d.deviceName, connected: d.connected, totalBytes: d.totalBytes, freeBytes: d.freeBytes })));
        }
        case "GET /linked/list":
          return this.send(res, 200, await this.linked(async (c) => c.list(url.searchParams.get("path") ?? ""), url.searchParams.get("drive") ?? ""));
        case "GET /linked/file": {
          const path = url.searchParams.get("path") ?? "";
          const from = await this.linked((c) => c.file(path, req.headers.range), url.searchParams.get("drive") ?? "");
          if (!from.ok && from.status !== 206)
            throw new HttpError(from.status === 503 ? 503 : 404, "That file can't be read from the Mac right now.");
          const headers = { "content-type": MIME[extname2(path).toLowerCase()] ?? from.headers.get("content-type") ?? "application/octet-stream", "accept-ranges": "bytes", ...cors };
          for (const h of ["content-length", "content-range", "etag"])
            if (from.headers.get(h))
              headers[h] = from.headers.get(h);
          res.writeHead(from.status, headers);
          if (!from.body)
            return res.end();
          const stream = Readable2.fromWeb(from.body);
          req.on("close", () => stream.destroy());
          stream.on("error", () => res.destroy());
          stream.pipe(res);
          return;
        }
        case "POST /linked/download": {
          const b = await this.body(req);
          return this.send(res, 200, await this.linkedDownload(String(b.drive ?? ""), b.paths ?? [], b.dest ? String(b.dest) : null, b.parentId ? String(b.parentId) : null));
        }
        case "POST /sync":
          await this.engineOrThrow().syncNow(true);
          return this.send(res, 200, { ok: true });
        default:
          return this.fail(res, 404, "No such route.");
      }
    } catch (e) {
      if (e instanceof HttpError || e instanceof SignInError)
        return this.fail(res, e.status, e.message);
      if (e instanceof DriveUnavailable)
        return this.fail(res, 409, e.message);
      if (this.daemon?.isSignedOut(e))
        return this.fail(res, 409, "The server doesn't take this computer's sign-in any more. Sign in again.");
      if (isApiError(e))
        return this.fail(res, e.status >= 500 ? 502 : e.status, e.words);
      throw e;
    }
  }
  async keeping(ids, change) {
    const engine = this.engineOrThrow();
    if (!ids.every((id) => engine.item(String(id))))
      throw new HttpError(404, "That item is gone.");
    const answer = await change(engine);
    this.hasChanged();
    this.broadcast("status", this.status());
    return answer;
  }
  onDrive(path) {
    try {
      return insideDrive(path, externalDrives());
    } catch (e) {
      throw new HttpError(403, e instanceof Error ? e.message : String(e));
    }
  }
  linkedCache = null;
  linkClients = /* @__PURE__ */ new Map();
  async linkedDrives(fresh = false) {
    if (!this.daemon)
      throw new HttpError(409, "Not signed in.");
    if (!fresh && this.linkedCache && Date.now() - this.linkedCache.at < 2e4)
      return this.linkedCache.drives;
    try {
      const drives = await this.daemon.api.links();
      this.linkedCache = { at: Date.now(), drives };
      this.linkClients.clear();
      return drives;
    } catch (e) {
      if (this.linkedCache)
        return this.linkedCache.drives;
      if (isApiError(e))
        throw e;
      return [];
    }
  }
  async linked(job, driveId) {
    const drive = (await this.linkedDrives()).find((d) => d.id === driveId);
    if (!drive)
      throw new HttpError(404, "That drive is no longer linked.");
    let client = this.linkClients.get(driveId);
    if (!client)
      this.linkClients.set(driveId, client = new LinkClient(drive));
    try {
      return await job(client);
    } catch (e) {
      if (e instanceof LinkUnreachable)
        throw new HttpError(503, e.message);
      if (e instanceof HttpError || isApiError(e))
        throw e;
      throw new HttpError(502, e instanceof Error ? e.message : String(e));
    }
  }
  async linkedDownload(driveId, paths2, dest, parentId) {
    const failed = [];
    let done = 0;
    let into = dest ?? downloadsFolder();
    let staging = null;
    if (parentId) {
      const engine = this.engineOrThrow();
      if (engine.item(parentId)?.kind !== "folder")
        throw new HttpError(404, "That folder is gone.");
      mkdirSync12(this.paths.state, { recursive: true });
      into = staging = mkdtempSync(join13(this.paths.state, "linked-"));
    } else {
      try {
        mkdirSync12(into, { recursive: true });
      } catch {
        throw new HttpError(400, "Choose a folder to download into.");
      }
    }
    const made = [];
    try {
      for (const path of paths2) {
        try {
          made.push(await this.linked((c) => c.download(String(path), into), driveId));
          done++;
        } catch (e) {
          failed.push(`${String(path).split("/").pop()}: ${e instanceof Error ? e.message : String(e)}`);
        }
      }
      if (parentId && made.length) {
        const r = await this.engineOrThrow().importPaths(parentId, made);
        failed.push(...r.failed);
        done = r.added + r.waiting;
      }
    } finally {
      if (staging)
        rmSync8(staging, { recursive: true, force: true });
    }
    return { done, failed, into: parentId ? null : into };
  }
  async login(b) {
    if (this.moving)
      throw new HttpError(409, `${DRIVE} is being moved. Sign in when it's done.`);
    const server = String(b.server ?? "").trim();
    const email = String(b.email ?? "").trim();
    const password = String(b.password ?? "");
    if (!server || !email || !password)
      throw new HttpError(400, "Server, email and password are all needed.");
    await this.beSignedIn(await askServer(server, email, password, b.name), b.choose === true);
    this.asking.stop();
    return this.status();
  }
  signingIn = Promise.resolve();
  beSignedIn(session, choose) {
    const done = this.signingIn.then(async () => {
      while (this.moving)
        await this.moving.done;
      await this.daemon?.stop();
      this.daemon = null;
      try {
        this.withStore((store) => signIn(store, this.paths, session, choose));
      } finally {
        void this.startDaemonIfSignedIn();
        this.broadcast("status", this.status());
      }
    });
    this.signingIn = done.catch(() => {
    });
    return done;
  }
  async servePreview(req, res, id) {
    const item = this.engineOrThrow().item(id);
    if (!item || item.kind !== "file")
      throw new HttpError(404, "That file is gone.");
    if (!needsConversion(item.name))
      return this.serveFile(req, res, id);
    const seen = this.engineOrThrow().seenAs(id);
    if (!seen)
      throw new HttpError(404, NOT_HERE);
    let jpeg;
    try {
      jpeg = await this.previews.jpegFor(item.path, seen);
    } catch (e) {
      throw new HttpError(415, `Couldn't make a preview of \u201C${item.name}\u201D: ${e instanceof Error ? e.message : String(e)}`);
    }
    return this.servePath(req, res, jpeg, "image/jpeg");
  }
  serveFile(req, res, id) {
    const item = this.engineOrThrow().item(id);
    if (!item || item.kind !== "file")
      throw new HttpError(404, "That file is gone.");
    const seen = this.engineOrThrow().seenAs(id);
    if (!seen)
      throw new HttpError(404, NOT_HERE);
    return this.servePath(req, res, item.path, typeOf(item.name), tagOf(seen));
  }
  async serveLink(req, res, path) {
    const linked = this.links.read(path);
    if (!linked || !isOurs(req.socket))
      throw new HttpError(403, "Not allowed.");
    const { here, known, ask } = await this.lookUp(linked, Number(/^bytes=(\d+)-/.exec(req.headers.range ?? "")?.[1] ?? 0));
    if (!known)
      return this.servePath(req, res, here, typeOf(here));
    return sendBytes(req, res, known.sizeBytes, { "content-type": typeOf(`file.${known.ext}`) }, (part, gone) => Readable2.from(fromStorage(ask, known, part, gone, () => unreadBy(req.socket)), { highWaterMark: 1 }));
  }
  async lookUp({ id, versionId, prefer }, from) {
    const here = prefer === "original" && this.engineOrThrow().copyOf(id, versionId);
    if (here)
      return { here, known: null };
    const ask = (at) => this.daemon.api.version(id, versionId, prefer, at);
    return { known: await this.fromServer(() => ask(from)), ask };
  }
  async fromServer(question2) {
    const isAway = () => new HttpError(503, "Your Drive server doesn't answer right now.");
    if (this.engineOrThrow().offline)
      throw isAway();
    try {
      return await question2();
    } catch (e) {
      throw isUnreachable(e) ? isAway() : e;
    }
  }
  async about(id) {
    const item = this.engineOrThrow().item(id);
    if (!item)
      throw new HttpError(404, "That item is gone.");
    const { api } = this.daemon;
    if (item.kind === "folder")
      return { added: { at: (await this.fromServer(() => api.getNode(id))).createdAt, device: null }, changed: null };
    const [versions, devices] = await this.fromServer(() => Promise.all([api.listVersions(id), api.devices()]));
    const first = versions.filter((v) => !v.isConflict).pop();
    const current = versions.find((v) => v.isCurrent);
    if (!first || !current)
      throw new HttpError(404, `That file isn't in ${DRIVE} yet.`);
    const [added, changed] = [first, current].map((v) => ({ at: v.createdAt, device: devices.find((d) => d.id === v.deviceId)?.name ?? null }));
    return { added, changed: current.id === first.id ? null : changed };
  }
  servePath(req, res, path, type, tag = null) {
    let size;
    try {
      size = statSync7(path).size;
    } catch {
      throw new HttpError(404, NOT_HERE);
    }
    return sendBytes(req, res, size, { "content-type": type, ...tag && { etag: tag }, ...cors }, (part) => createReadStream(path, part));
  }
};
var HttpError = class extends Error {
  status;
  constructor(status2, message) {
    super(message);
    this.status = status2;
  }
};
var cors = {
  "access-control-allow-origin": "*",
  "access-control-allow-headers": "authorization, content-type",
  "access-control-allow-methods": "GET, POST, OPTIONS",
  "access-control-expose-headers": "etag"
};
var NOT_HERE = "That file isn't on this computer yet.";
var tagOf = (s) => s && `"${s.mtimeMs}_${s.size}_${s.ino}"`;
function stampOf(tag) {
  const [, mtimeMs, size, ino] = /^"(-?[\d.]+)_(\d+)_(-?\d+)"$/.exec(String(tag)) ?? [];
  return ino === void 0 ? null : { mtimeMs: Number(mtimeMs), size: Number(size), ino: Number(ino) };
}
function diskMessage(e) {
  const code = e?.code;
  if (code === "ENOSPC")
    return "The disk is full.";
  if (code === "EACCES" || code === "EPERM")
    return "This computer wasn't allowed to change a file there.";
  if (code === "EROFS")
    return "The disk is read-only.";
  if (code === "EIO" || code === "ENODEV")
    return "The disk stopped answering.";
  const text = e instanceof Error ? e.message : String(e);
  return /[.!?]$/.test(text) ? text : `${text}.`;
}

// src/cli.ts
var paths = resolvePaths();
function arg(name) {
  const i = process.argv.indexOf(`--${name}`);
  return i > 0 ? process.argv[i + 1] : void 0;
}
var has = (name) => process.argv.includes(`--${name}`);
async function askPassword(prompt) {
  if (has("password-stdin")) {
    let text = "";
    for await (const piece of process.stdin.setEncoding("utf8"))
      text += piece;
    return text.replace(/\r?\n$/, "");
  }
  if (process.env.AQUARIUS_SYNC_PASSWORD)
    return process.env.AQUARIUS_SYNC_PASSWORD;
  if (!process.stdin.isTTY) {
    console.error("No terminal to ask for the password in. Run this in a terminal, or set AQUARIUS_SYNC_PASSWORD.");
    process.exit(2);
  }
  let muted = false;
  const out = new Writable({
    write(chunk, _enc, cb) {
      if (!muted)
        process.stdout.write(chunk);
      cb();
    }
  });
  const rl = createInterface({ input: process.stdin, output: out, terminal: true });
  return new Promise((resolve5) => {
    rl.question(prompt, (answer) => {
      rl.close();
      process.stdout.write("\n");
      resolve5(answer);
    });
    muted = true;
  });
}
async function byService(path, body = {}) {
  const service = await running(paths, 1e4);
  if (!service)
    return false;
  const res = await fetch(service.url + path, { method: "POST", headers: service.headers, body: JSON.stringify(body) });
  if (!res.ok)
    throw new Error((await res.json()).error);
  return true;
}
async function login() {
  const server = arg("server");
  const email = arg("email");
  if (!server || !email) {
    console.error("usage: aquarius-sync login --server http://<box>:8787 --email <email> [--name <device name>] [--choose] [--password-stdin] [--json]");
    process.exit(2);
  }
  const name = arg("name");
  const choose = has("choose");
  const password = await askPassword("Password: ");
  try {
    if (!password)
      throw new Error("The password is missing.");
    const isRunning = await byService("/login", { server, email, password, name, choose });
    if (!isRunning) {
      const session = await askServer(server, email, password, name);
      mkdirSync13(paths.state, { recursive: true, mode: 448 });
      const store = new Store(storeFile(paths));
      try {
        signIn(store, paths, session, choose);
      } finally {
        store.close();
      }
    }
    const s = loadSession(sessionFile(paths));
    if (has("json"))
      return console.log(JSON.stringify({ ok: true, server: s.server, email: s.email, device: s.deviceName, folder: savedRoot(paths), isRunning }));
    console.log(`Signed in as ${s.email} on ${s.server}. This machine is "${s.deviceName}".`);
    console.log(`Your files will be in ${savedRoot(paths)}.${isRunning ? "" : " Start syncing with: systemctl --user start aquarius-sync"}`);
  } catch (e) {
    const error = e instanceof Error ? e.message : String(e);
    if (has("json"))
      console.log(JSON.stringify({ ok: false, error }));
    else
      console.error(error);
    process.exitCode = 1;
  }
}
function status() {
  const session = loadSession(sessionFile(paths));
  if (!session) {
    console.log("Signed out. Run: aquarius-sync login --server http://<box>:8787 --email <email>");
    return;
  }
  const file = statusFile(paths);
  if (!existsSync12(file)) {
    console.log(`Signed in as ${session.email} on ${session.server} ("${session.deviceName}"). The service is not running.`);
    return;
  }
  const s = JSON.parse(readFileSync10(file, "utf8"));
  const ageSec = Math.round((Date.now() - Date.parse(s.updatedAt)) / 1e3);
  console.log(`State:      ${s.state}${ageSec > 120 && s.state !== "offline" ? ` (last update ${ageSec}s ago \u2014 is the service running?)` : ""}`);
  const away = s.location.missing ? `\u201C${basename11(s.location.missing)}\u201D is on a disk that isn't connected` : "not there now";
  console.log(`Folder:     ${s.root}${s.state === "unavailable" ? ` (${away}: syncing is paused, nothing is deleted)` : ""}`);
  console.log(`Server:     ${s.server} (${s.connected ? "connected" : "not connected"})`);
  if (s.mustSignIn)
    console.log(`Sign in:    the server doesn't know this machine any more. Run: aquarius-sync login --server ${session.server} --email ${session.email}`);
  console.log(`This box:   ${s.device}`);
  const says = (what, some, more = "") => some && console.log(`${what} ${some.files} file(s), ${gb(some.bytes)}${more}`);
  says("Going up:  ", s.toSend);
  says("Coming:    ", s.downloading);
  says("No room:   ", s.noRoom, ": they come by themselves once this disk isn't so full any more");
  if (s.waitingToSettle)
    console.log(`Settling:   ${s.waitingToSettle} file(s) still changing`);
  for (const w of s.waitingOnLease)
    console.log(`Waiting:    ${w.path} \u2014 open on ${w.holder}`);
  for (const c of s.recentConflicts.slice(0, 5))
    console.log(`Kept both:  ${c.copy}`);
  if (s.lastError)
    console.log(`Last error: ${s.lastError}`);
}
async function run2() {
  const ms = (name) => process.env[name] ? Number(process.env[name]) : void 0;
  const service = new Service(paths, {
    bookmark: process.platform === "linux" && !process.env.AQUARIUS_SYNC_ROOT,
    notify: process.env.AQUARIUS_SYNC_NOTIFY?.split(" ").filter(Boolean),
    quietMs: ms("AQUARIUS_SYNC_QUIET_MS"),
    idle: {
      afterMs: ms("AQUARIUS_SYNC_IDLE_MS") ?? 5 * 6e4,
      end: () => {
        console.log("Nobody is signed in, and nobody wants to be: it ends until somebody does.");
        void shutdown();
      }
    }
  });
  const shutdown = () => service.stop().then(() => process.exit(0));
  process.on("SIGTERM", shutdown);
  process.on("SIGINT", shutdown);
  try {
    await service.start();
  } catch (e) {
    if (!(e instanceof RunsAlready))
      throw e;
    return console.log(e.message);
  }
  if (!loadSession(sessionFile(paths)))
    console.log("Not signed in yet: sign in from the Drive app, or with `aquarius-sync login`.");
}
async function logout() {
  if (!await byService("/logout"))
    signOut(paths);
  console.log(`Signed out. Your files stay in ${savedRoot(paths)}.`);
}
var commands = { login, status, run: run2, serve: run2, logout };
var cmd = process.argv[2];
if (!cmd || !commands[cmd]) {
  console.log(`aquarius-sync \u2014 keeps your ${DRIVE} folder (${savedRoot(paths)}) in step with your Drive
`);
  console.log("  login --server <url> --email <email>   sign this machine in");
  console.log("  status                                 what it is doing now");
  console.log("  serve                                  the background service the Drive app talks to (systemd starts this)");
  console.log("  logout                                 sign out (your files stay)");
  process.exit(cmd ? 2 : 0);
}
await commands[cmd]();
