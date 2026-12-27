
const mongoose = require("mongoose");

const activitySchema = new mongoose.Schema(
    {
        purpose: {
            type: String,
            trim: true,
            maxlength: 200
        },

        vehicleNumber: {
            type: String,
            trim: true,
            uppercase: true,
            default: null
        },

        entryTime: {
            type: Date,
            default: null
        },

        exitTime: {
            type: Date,
            default: null
        }
    },
    { timestamps: false }
);


const organizationVisitHistorySchema = new mongoose.Schema(
    {
        organizationId: {
            type: mongoose.Schema.Types.ObjectId,
            ref: "Organization",
            required: true,
             immutable: true
        },

        visitorId: {
            type: mongoose.Schema.Types.ObjectId,
            ref: "PermanentVisitor",
            default: null,
             immutable: true
        },

        visitDate: {
            type: String,
            required: true,
            immutable: true,
            match: /^\d{4}-\d{2}-\d{2}$/
        },

        name: {
            type: String,
            required: true,
            trim: true
        },

        email: {
            type: String,
            trim: true,
            lowercase: true,
            default: null
        },

        phoneNumber: {
            type: String,
            required: true,
            trim: true
        },

        address: {
            type: String,
            trim: true
        },

        age: {
            type: Number,
            min: 1,
            max: 120
        },

        gender: {
            type: String,
            trim: true
        },

        identityCiphertext: {
            type: String,
            required: true,
            immutable: true,
            select: false,
           match: /^v1\.[0-9a-f]{24}\.[0-9a-f]{24}\.[0-9a-f]{32}$/
        },

        identityLookup: {
    type: String,
    required: true,
    select: false,
    immutable: true,
    match: /^[0-9a-f]{64}$/
},

        activity: {
            type: [activitySchema],
            default: []
        }
    },
    { timestamps: true }
);


// Registered visitor: one document per organization per date
organizationVisitHistorySchema.index(
    {
        organizationId: 1,
        visitorId: 1,
        visitDate: -1
    },
    {
        unique: true,
        partialFilterExpression: {
            visitorId: { $type: "objectId" }
        }
    }
);


// Aadhaar-based history search for both visitor types
organizationVisitHistorySchema.index(
    {
        organizationId: 1,
        identityLookup: 1,
        visitDate: -1,
        visitorId: 1
    },
    {
        name: "org_identity_day_visitor_v1",
        unique: true
    }
);


// Organization-wise date history
organizationVisitHistorySchema.index(
    {
        organizationId: 1,
        visitDate: -1,
        _id: -1
    },
    {
        name: "org_day_cursor_v1"
    }
);


const OrganizationVisitHistory = mongoose.model(
    "OrganizationVisitHistory",
    organizationVisitHistorySchema
);

module.exports = OrganizationVisitHistory;
