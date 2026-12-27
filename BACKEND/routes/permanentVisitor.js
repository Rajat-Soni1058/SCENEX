const express = require("express");
const router = express.Router();
const bcrypt = require("bcryptjs");

const { Types } = require("mongoose");
const Pvisitor = require("../model/permanentVisitorModel");
const {checkValidPvisitor}= require("../middleware/checkValidPVisitor")
const {createPvisitorToken}=require("../services/createPVisitorToken");
const { protectVisitor,maskedVisitor,InvalidIdentity } = require("../services/identity");

const blockedMessage ="Your SCENEX account is currently blocked. Account deletion through the application is temporarily unavailable ."+
"To request account deletion or a review of your account restrictions, please contact us from your registered Gmail address.";

// route to signup for new pvisitor // ------->
router.route("/signup").post(async (req, res) => {

  try {
    const {
      name,
      password,
      email,
      address,
      age,
      gender,
      phoneNumber,
      identityNumber,
      purpose
    } = req.body||{};

    // Check required fields
   if (
  typeof name !== "string" ||
  !name.trim() ||
  typeof password !== "string" ||
  !password ||
  !identityNumber
  ) {
  return res.status(400).json({
    error: "Name, password and Aadhaar number are required."
  });
  }

  // Normalize email
  const accountEmail = typeof email === "string"? email.trim().toLowerCase() : "";

  // Validate Gmail address
  if (!/^[^\s@]+@gmail\.com$/.test(accountEmail)) {
  return res.status(400).json({
    error: "Please enter a valid Gmail address."
  });
  }

   // Generate visitor ID before saving in MongoDB
   const visitorId = new Types.ObjectId();

   // Validate, encrypt and generate HMAC
   const {identityCiphertext,identityLookup} = protectVisitor(identityNumber, visitorId);
   
    // Check duplicate email or Aadhaar
   const exists = await Pvisitor.exists({
     $or: [{ email: accountEmail },{ identityLookup }]});

   if (exists) {
   return res.status(409).json({
    error: "Email or Aadhaar number is already registered."
  });
  }

    // Hash password
    const hashedpassword = await bcrypt.hash(password, 10);

    // Create new permanent visitor
      const newPVisitor = await Pvisitor.create({
         _id: visitorId,
         name,
         email: accountEmail,
         password: hashedpassword,
         address,
         age,
         gender,
         phoneNumber,
         identityCiphertext,
         identityLookup,
         purpose
         });

        // Generate JWT using visitor ID
       const token = createPvisitorToken({
               _id: newPVisitor._id
              });

// Prepare visitor response
const visitorResponse = {
  name: newPVisitor.name,
  email: newPVisitor.email,
  address: newPVisitor.address,
  age: newPVisitor.age,
  gender: newPVisitor.gender,
  phoneNumber: newPVisitor.phoneNumber,
  purpose: newPVisitor.purpose,
  isBlocked: newPVisitor.isBlocked,
  createdAt: newPVisitor.createdAt,
  updatedAt: newPVisitor.updatedAt,
  identityNumber: maskedVisitor(newPVisitor)
};

// Prevent response caching
res.set("Cache-Control", "no-store");

return res.status(201).json({
  message: "Signup successful",
  token,
  visitor: visitorResponse
});
  }
   catch (error) {

    // Handle invalid Aadhaar number
       if (error instanceof InvalidIdentity) {
           return res.status(400).json({
            error: error.message
           });
         }

    // Handle duplicate email or Aadhaar
       if (error.code === 11000) {
          return res.status(409).json({
           error: "Email or Aadhaar number is already registered."
          });
        }

    if ( error.name === "ValidationError" || error.name === "CastError") {
        return res.status(400).json({
            error: "Invalid visitor information."
        });
    }

    console.error("Visitor signup failed:", error.name);
    return res.status(500).json({
        error: "Internal server error during signup."
    });
}

});


// Route for signin //--------------->
router.route("/signin").post(async (req, res) => {
  try {

    const { email, password } = req.body || {};

  // Check required fields
  if (typeof email !== "string" ||!email.trim() || typeof password !== "string" || !password ) {
      return res.status(400).json({
      error: "Email and password are required."
    });
  }

        // Find visitor by email
        const visitor = await Pvisitor.findOne({
                  email: email.trim().toLowerCase()
          }).select("+password +identityCiphertext +identityLookup");
           

          if (!visitor) {
            return res.status(401).json({
                error: "Invalid email "
                });
            }


        // Verify password
        if (!(await bcrypt.compare(password, visitor.password))) {
           return res.status(401).json({
            error: "Invalid password."
           });
           }

        // Check whether account is blocked
       if (visitor.isBlocked) {
          return res.status(403).json({
          error: "Your SCENEX account is currently blocked. Mail us from your registered email address and briefly explain your concern."
       });
      }

        // Generate JWT
        const token = createPvisitorToken({
             _id: visitor._id
        });

        // Prepare visitor response
         const visitorData = {
           name: visitor.name,
           email: visitor.email,
           address: visitor.address,
           age: visitor.age,
           gender: visitor.gender,
           phoneNumber: visitor.phoneNumber,
           purpose: visitor.purpose,
           isBlocked: visitor.isBlocked,
           createdAt: visitor.createdAt,
           updatedAt: visitor.updatedAt,
          // Return masked Aadhaar
          identityNumber: maskedVisitor(visitor)
        };

        // Prevent response caching
        res.set("Cache-Control", "no-store");

        return res.status(200).json({
           message: "Signin successful",
           token,
           visitor: visitorData
        });

  } catch (error) {
    return res.status(500).json({
      error: "Internal server error"
    });
  }
});


// Update permanent visitor information
router.route("/updateinfo").put(checkValidPvisitor, async (req, res) => {
  try {
    const pvisitorId = req.pvisitor.id;
    const body = req.body || {};

// Fields allowed for editing
const editable = [
  "name",
  "email",
  "address",
  "age",
  "gender",
  "phoneNumber",
  "purpose"
];

const allowed = [
  ...editable,
  "oldPassword",
  "newPassword"
];

// Reject unsupported fields
if (Object.keys(body).some(field => !allowed.includes(field))) {
  return res.status(400).json({
    message: "Unsupported field. Aadhaar cannot be edited."
  });
}

const { oldPassword, newPassword } = body;

const updateData = {};

// Prepare profile fields for update
for (const field of editable) {
  if (body[field] !== undefined) {
    updateData[field] = body[field];
  }
}

// Validate Gmail address
if (body.email !== undefined) {

  if (
    typeof body.email !== "string" ||
    !/^[^\s@]+@gmail\.com$/i.test(body.email.trim())
  ) {
    return res.status(400).json({
      message: "Please enter a valid Gmail address."
    });
  }

  updateData.email = body.email.trim().toLowerCase();
}


    const changingPassword =
  oldPassword !== undefined ||
  newPassword !== undefined;

// Check whether anything needs updating
if (
  !changingPassword &&
  Object.keys(updateData).length === 0
) {
  return res.status(400).json({
    message: "No information provided for update"
  });
}

// Validate password change request
if (changingPassword) {

  if (
    typeof oldPassword !== "string" ||
    !oldPassword ||
    typeof newPassword !== "string" ||
    !newPassword
  ) {
    return res.status(400).json({
      message: "Both old password and new password are required"
    });
  }

  if (oldPassword === newPassword) {
    return res.status(400).json({
      message: "New password must be different from the old password"
    });
  }
}

// Fetch visitor
const current = await Pvisitor.findById(pvisitorId).select("+password +identityCiphertext +identityLookup");

if (!current) {
  return res.status(404).json({
    message: "User not found"
  });
}

// Check blocked status
if (current.isBlocked) {
  return res.status(403).json({
    message: "Your account is blocked"
  });
}

const filter = {
  _id: pvisitorId,
  isBlocked: { $ne: true }
};

// Verify old password
if (changingPassword) {

  const isPasswordCorrect = await bcrypt.compare(
    oldPassword,
    current.password
  );

  if (!isPasswordCorrect) {
    return res.status(401).json({
      message: "Old password is incorrect. No information was updated."
    });
  }

  filter.password = current.password;

  updateData.password = await bcrypt.hash(newPassword, 10);
}

// Prepare masked Aadhaar before updating
const maskedNumber = maskedVisitor(current);

  const updatedVisitor = await Pvisitor.findOneAndUpdate(
  filter,
  { $set: updateData },
  {
    returnDocument: "after",
    runValidators: true
  }
).select("-password -suspiciousCount -_id");

if (!updatedVisitor) {
  return res.status(409).json({
    message: "Account unavailable or changed. Please sign in again."
  });
}

// Prepare response
const visitorData = {
  name: updatedVisitor.name,
  email: updatedVisitor.email,
  address: updatedVisitor.address,
  age: updatedVisitor.age,
  gender: updatedVisitor.gender,
  phoneNumber: updatedVisitor.phoneNumber,
  purpose: updatedVisitor.purpose,
  isBlocked: updatedVisitor.isBlocked,
  createdAt: updatedVisitor.createdAt,
  updatedAt: updatedVisitor.updatedAt,
  identityNumber: maskedNumber
};

res.set("Cache-Control", "no-store");

return res.status(200).json({
  message: "Visitor information updated successfully",
  visitor: visitorData
});

  } catch (error) {
    console.error("Update visitor failed:", error.name);
    // Handle duplicate email errors
    if (error.code === 11000) {
      return res.status(409).json({
        message: "Email address is already registered"
      });
    }

    // Handle Mongoose validation errors
    if (error.name === "ValidationError" || error.name === "CastError") {
      return res.status(400).json({
       message: "Invalid visitor information."
      });
    }

    return res.status(500).json({
      message: "Internal server error ,Please try after sometime"
    });
  }
});


// Route to delete the account----------->

router.route("/delete").delete(checkValidPvisitor, async (req, res) => {
  try {
    const pvisitorId = req.pvisitor.id;
    const { password } = req.body||{};

    if (typeof password !== "string" || !password){
      return res.status(400).json({
        message: "Password is required to delete your account"
      });
    }
    // Find the visitor account ---------->
    const visitor = await Pvisitor.findById(pvisitorId).select("password");

    if (!visitor) {
      return res.status(404).json({
        message: "Visitor account not found"
      });
    }

    //Verify the password
    const isPasswordCorrect = await bcrypt.compare(
      password,
      visitor.password
    );

    if (!isPasswordCorrect) {
      return res.status(401).json({
        message: "Incorrect password"
      });
    }

    // Delete only if the visitor is not blocked
    const deleted = await Pvisitor.findOneAndDelete({
        _id: pvisitorId,
        password: visitor.password,
        isBlocked: false
    }).select("_id");

    if(!deleted) {
    // Check whether the visitor is blocked
    const blocked = await Pvisitor.exists({
     _id: pvisitorId,
     isBlocked: true
    });

    if (blocked){
      return res.status(403).json({
      code: "ACCOUNT_BLOCKED",
      message: blockedMessage
    });
   }

    return res.status(409).json({
     message: "Account unavailable or changed. Please sign in again."
  });

}

    // Send success response
    return res.status(200).json({
      message: "Visitor account deleted successfully"
    });

  } catch (error) {
      console.error("Account deletion failed:", error.name);

    return res.status(500).json({
      message: "Internal server error"
    });
  }
});


module.exports = router;