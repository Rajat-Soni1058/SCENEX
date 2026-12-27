const mongoose = require("mongoose");

const permanentVisitorSchema = new mongoose.Schema(
  {
    name: {
      type: String,
      required: true,
      trim: true
    },

    email: {
      type: String,
      required: true,
      trim: true,
      lowercase: true,
      unique: true,
      match: [
        /^[^\s@]+@gmail\.com$/i,
        "Please enter a Gmail address ending in @gmail.com"
      ]
    },

    password: {
      type: String,
      required: true
    },

    address: {
      type: String,
      required: true,
      trim: true
    },

    age: {
      type: Number,
      min: 1,
      max: 120
    },

    gender: {
      type: String,
      enum: ["male", "female", "other"]
    },

    phoneNumber: {
      type: String,
      required: true,
      trim: true
    },

    // Encrypted Aadhaar in the format v1.iv.ciphertext.tag
    identityCiphertext: {
      type: String,
      required: true,
      select: false,
      immutable: true,
      match: /^v1\.[a-f0-9]{24}\.[a-f0-9]{24}\.[a-f0-9]{32}$/
    },

    // HMAC-SHA256 for duplicate Aadhaar detection
    identityLookup: {
      type: String,
      required: true,
      unique: true,
      select: false,
      immutable: true,
      match: /^[a-f0-9]{64}$/
    },

    purpose: {
      type: String,
      trim: true,
      maxlength: 200
    },

    suspiciousCount: {
      type: Number,
      default: 0,
      min: 0
    },

    isBlocked: {
      type: Boolean,
      default: false
    }
  },
  {
    timestamps: true
  }
);

const Pvisitor = mongoose.model("PermanentVisitor", permanentVisitorSchema);
module.exports = Pvisitor;