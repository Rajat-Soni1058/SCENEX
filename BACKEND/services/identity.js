const crypto = require("node:crypto");
const { validateAadhaarNumber } = require("./isValidAadhaarNumber");


// READ AND VALIDATE SECRET KEYS ---------------------->
function readKey(name) {
  const value = process.env[name];

  if (!value || !/^[a-f0-9]{64}$/i.test(value)) {
    throw new Error(name + " must contain exactly 64 hexadecimal characters.");
  }
  return Buffer.from(value, "hex");
}


const encryptionKey = readKey("ENC_KEY_FOR_AADHAAR");
const lookupKey = readKey("LOOKUP_KEY_FOR_AADHAAR");


// Check whether both keys are different
if (encryptionKey.equals(lookupKey)) {
  throw new Error(
    "Generate separate keys for encryption and lookup."
  );
}


// CUSTOM ERROR FOR INVALID AADHAAR ---------------------->
class InvalidIdentity extends Error {
  constructor() {
    super("Please enter a valid Aadhaar number.");
    this.name = "InvalidIdentity";
  }
}


// VALIDATE AND NORMALIZE AADHAAR ---------------------->
function normalize(input) {
  if (typeof input !== "string" || input.length > 64) {
    throw new InvalidIdentity();
  }
  const result = validateAadhaarNumber(input);

  if (!result.valid ||!/^[2-9][0-9]{11}$/.test(result.normalizedNumber)) {
    throw new InvalidIdentity();
  }
  return result.normalizedNumber;
}


// GENERATE HMAC FOR DUPLICATE DETECTION ---------------------->
function lookupForDigits(digits) {

  const message = JSON.stringify(["SCENEX","v1","visitor",digits]);
  return crypto.createHmac("sha256", lookupKey).update(message).digest("hex");
}


function visitorLookup(input) {
  return lookupForDigits(normalize(input));
}


// BIND ENCRYPTED AADHAAR TO VISITOR ID ---------------------->
function recordContext(visitorId, lookup) {
  const id = String(visitorId).toLowerCase();
  if (!/^[a-f0-9]{24}$/.test(id)) {
    throw new Error(
      "A MongoDB visitor ObjectId is required."
    );
  }
  const fields = ["SCENEX","aadhaar","v1","visitor",id,lookup];
  return Buffer.from(JSON.stringify(fields), "utf8");
}


// ENCRYPT AADHAAR NUMBER ---------------------->

// Bind temporary visitor encryption to identityLookup
function temporaryContext(lookup) {
    return Buffer.from(
        JSON.stringify([
            "SCENEX",
            "aadhaar",
            "v1",
            "temporary",
            lookup
        ]),
        "utf8"
    );
}


// Permanent visitor encryption
function protectVisitor(input, visitorId) {
    return encryptIdentity(
        input,
        lookup => recordContext(visitorId, lookup)
    );
}


// Temporary visitor encryption
function protectTemporaryVisitor(input) {
    return encryptIdentity(input, temporaryContext);
}


// Common encryption function
function encryptIdentity(input, makeContext) {

  // Validate and normalize Aadhaar
  const digits = normalize(input);
  // Generate HMAC
  const identityLookup = lookupForDigits(digits);
  // Generate a fresh random IV
  const iv = crypto.randomBytes(12);
  // Initialize AES-256-GCM encryption
  const cipher = crypto.createCipheriv(
    "aes-256-gcm",
    encryptionKey,
    iv,
    {
      authTagLength: 16
    }
  );
 // Bind encrypted data to this visitor
cipher.setAAD(makeContext(identityLookup));
  // Encrypt Aadhaar number
  const encrypted = Buffer.concat([
    cipher.update(digits, "ascii"),
    cipher.final()
  ]);

  // Store version, IV, encrypted data and authentication tag
  const identityCiphertext = [
    "v1",
    iv.toString("hex"),
    encrypted.toString("hex"),
    cipher.getAuthTag().toString("hex")
  ].join(".");

  return {
    identityCiphertext,
    identityLookup
  };
}


// DECRYPT AADHAAR NUMBER ---------------------->
// Permanent visitor decryption
function openVisitor(visitor) {
    return decryptIdentity(
        visitor,
        lookup => recordContext(visitor._id, lookup)
    );
}


// Temporary visitor decryption
function openTemporaryVisitor(history) {
    return decryptIdentity(history, temporaryContext);
}


// Common decryption function
function decryptIdentity(visitor, makeContext) {

    const {
        identityCiphertext,
        identityLookup
    } = visitor;

  // Check stored encrypted data format
  if (typeof identityCiphertext !== "string" ||
    !/^v1\.[a-f0-9]{24}\.[a-f0-9]{24}\.[a-f0-9]{32}$/.test(identityCiphertext) ||
    typeof identityLookup !== "string" ||
    !/^[a-f0-9]{64}$/.test(identityLookup)
  ) {
    throw new Error(
      "Protected visitor identity is missing or malformed."
    );
  }


  // Separate IV, encrypted data and authentication tag
  const [, iv, encrypted, tag] = identityCiphertext.split(".");


  // Initialize decryption
  const decipher = crypto.createDecipheriv(
    "aes-256-gcm",
    encryptionKey,
    Buffer.from(iv, "hex"),
    {
     authTagLength: 16
    }
  );


  // Check visitor association
decipher.setAAD(makeContext(identityLookup));


  // Set authentication tag
  decipher.setAuthTag(Buffer.from(tag, "hex"));


  // Decrypt and authenticate Aadhaar number
  const digits = Buffer.concat([
    decipher.update(Buffer.from(encrypted, "hex")),
    decipher.final()
  ]).toString("ascii");


  // Verify decrypted Aadhaar against stored HMAC
  if (!/^[2-9][0-9]{11}$/.test(digits) ||
    lookupForDigits(digits) !== identityLookup
  ) {
    throw new Error(
      "Protected visitor identity is inconsistent."
    );
  }
  return digits;
}


// MASK AADHAAR NUMBER ---------------------->
function maskedVisitor(visitor) {
  return "XXXX XXXX " +  openVisitor(visitor).slice(-4);
}

// EXPORT FUNCTIONS ---------------------->
module.exports = {
    visitorLookup,
    protectVisitor,
    openVisitor,
    maskedVisitor,
    InvalidIdentity,
    protectTemporaryVisitor,
    openTemporaryVisitor
};