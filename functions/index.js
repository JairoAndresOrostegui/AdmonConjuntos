const {onCall, HttpsError} = require("firebase-functions/v2/https");
const {setGlobalOptions} = require("firebase-functions/v2");
const {initializeApp} = require("firebase-admin/app");
const {getAuth} = require("firebase-admin/auth");
const {getFirestore, FieldValue, Timestamp} = require("firebase-admin/firestore");

initializeApp();
setGlobalOptions({region: "southamerica-east1", maxInstances: 4});

const db = getFirestore();
const auth = getAuth();

async function requireAdministrator(request) {
  if (!request.auth) {
    throw new HttpsError("unauthenticated", "Debes iniciar sesión.");
  }
  const profile = await db.collection("users").doc(request.auth.uid).get();
  if (!profile.exists || profile.data().active !== true || profile.data().role !== "administrator") {
    throw new HttpsError("permission-denied", "Solo un administrador activo puede realizar esta operación.");
  }
  return request.auth.uid;
}

function requiredText(value, label) {
  if (typeof value !== "string" || value.trim() === "") {
    throw new HttpsError("invalid-argument", `${label} es obligatorio.`);
  }
  return value.trim();
}

function profileData(raw) {
  if (!raw || typeof raw !== "object") {
    throw new HttpsError("invalid-argument", "El perfil es obligatorio.");
  }
  const birthDate = new Date(requiredText(raw.birthDate, "La fecha de nacimiento"));
  if (Number.isNaN(birthDate.getTime())) {
    throw new HttpsError("invalid-argument", "La fecha de nacimiento no es válida.");
  }
  const validRoles = ["administrator", "boardMember", "resident"];
  if (!validRoles.includes(raw.role)) {
    throw new HttpsError("invalid-argument", "El rol no es válido.");
  }
  return {
    firstName: requiredText(raw.firstName, "Los nombres"),
    lastName: requiredText(raw.lastName, "Los apellidos"),
    documentType: requiredText(raw.documentType, "El tipo de documento"),
    documentNumber: requiredText(raw.documentNumber, "El documento"),
    birthDate: Timestamp.fromDate(birthDate),
    email: requiredText(raw.email, "El correo").toLowerCase(),
    phone: requiredText(raw.phone, "El teléfono"),
    emergencyContact: requiredText(raw.emergencyContact, "El contacto de emergencia"),
    role: raw.role,
    residencyStatus: requiredText(raw.residencyStatus, "La condición residencial"),
    unitId: typeof raw.unitId === "string" && raw.unitId ? raw.unitId : null,
    externalAddress: typeof raw.externalAddress === "string" ? raw.externalAddress.trim() : "",
    agencyName: typeof raw.agencyName === "string" ? raw.agencyName.trim() : "",
    agencyPhone: typeof raw.agencyPhone === "string" ? raw.agencyPhone.trim() : "",
    isPrimary: raw.isPrimary === true && typeof raw.unitId === "string" && raw.unitId !== "",
    active: raw.active !== false,
    updatedAt: FieldValue.serverTimestamp(),
  };
}

function traceProfile(profile) {
  return [
    `Nombre: ${profile.firstName || ""} ${profile.lastName || ""}`,
    `tipo documento: ${profile.documentType || ""}`,
    `documento: ${profile.documentNumber || ""}`,
    `nacimiento: ${profile.birthDate && profile.birthDate.toDate ? profile.birthDate.toDate().toISOString() : profile.birthDate || ""}`,
    `correo: ${profile.email || ""}`,
    `teléfono: ${profile.phone || ""}`,
    `emergencia: ${profile.emergencyContact || ""}`,
    `rol: ${profile.role || ""}`,
    `unidad: ${profile.unitId || "externo"}`,
    `dirección externa: ${profile.externalAddress || ""}`,
    `condición: ${profile.residencyStatus || ""}`,
    `inmobiliaria: ${profile.agencyName || ""}`,
    `teléfono inmobiliaria: ${profile.agencyPhone || ""}`,
    `principal: ${profile.isPrimary === true ? "sí" : "no"}`,
    `activo: ${profile.active !== false ? "sí" : "no"}`,
  ].join("; ");
}

async function writeAudit(actorId, action, entityType, entityId, summary) {
  const actor = await db.collection("users").doc(actorId).get();
  const data = actor.exists ? actor.data() : {};
  await db.collection("auditLogs").add({
    actorId,
    actorName: `${data.firstName || "Usuario"} ${data.lastName || ""}`.trim(),
    action,
    entityType,
    entityId,
    summary,
    createdAt: FieldValue.serverTimestamp(),
  });
}

async function enforcePrimary(uid, profile) {
  if (!profile.isPrimary || !profile.unitId) return;
  const others = await db.collection("users")
      .where("unitId", "==", profile.unitId)
      .get();
  const batch = db.batch();
  others.docs.filter((doc) => doc.id !== uid && doc.data().isPrimary === true).forEach((doc) => {
    batch.update(doc.ref, {isPrimary: false, updatedAt: FieldValue.serverTimestamp()});
  });
  await batch.commit();
}

async function ensureUniqueDocument(documentNumber, exceptUid) {
  const snapshot = await db.collection("users").where("documentNumber", "==", documentNumber).limit(2).get();
  if (snapshot.docs.some((doc) => doc.id !== exceptUid)) {
    throw new HttpsError("already-exists", "Ya existe un usuario con este documento.");
  }
}

async function ensureAdministratorRemains(uid, nextRole, nextActive) {
  const current = await db.collection("users").doc(uid).get();
  if (!current.exists || current.data().role !== "administrator") return;
  if (nextRole === "administrator" && nextActive === true) return;
  const admins = await db.collection("users")
      .where("role", "==", "administrator")
      .where("active", "==", true)
      .get();
  if (admins.size <= 1) {
    throw new HttpsError("failed-precondition", "Debe permanecer al menos un administrador activo.");
  }
}

exports.manageUser = onCall(async (request) => {
  const callerUid = await requireAdministrator(request);
  const action = request.data && request.data.action;

  if (action === "create") {
    const profile = profileData(request.data.profile);
    const password = requiredText(request.data.password, "La contraseña inicial");
    if (password.length < 8) {
      throw new HttpsError("invalid-argument", "La contraseña debe tener al menos 8 caracteres.");
    }
    await ensureUniqueDocument(profile.documentNumber, null);
    let userRecord;
    try {
      userRecord = await auth.createUser({
        email: profile.email,
        password,
        displayName: `${profile.firstName} ${profile.lastName}`,
        disabled: !profile.active,
      });
      await db.collection("users").doc(userRecord.uid).set(profile);
      await enforcePrimary(userRecord.uid, profile);
      await writeAudit(callerUid, "create", "user", userRecord.uid, `Usuario creado: ${profile.firstName} ${profile.lastName}`);
      return {uid: userRecord.uid};
    } catch (error) {
      if (userRecord) await auth.deleteUser(userRecord.uid).catch(() => {});
      if (error.code === "auth/email-already-exists") {
        throw new HttpsError("already-exists", "Ya existe una cuenta con este correo.");
      }
      throw error;
    }
  }

  const uid = requiredText(request.data.uid, "El identificador del usuario");
  if (action === "update") {
    const profile = profileData(request.data.profile);
    const previousSnapshot = await db.collection("users").doc(uid).get();
    const previous = previousSnapshot.exists ? previousSnapshot.data() : {};
    if (uid === callerUid && (profile.role !== "administrator" || profile.active !== true)) {
      throw new HttpsError("failed-precondition", "No puedes quitar tu propio acceso administrativo.");
    }
    await ensureUniqueDocument(profile.documentNumber, uid);
    await ensureAdministratorRemains(uid, profile.role, profile.active);
    const authUpdate = {
      email: profile.email,
      displayName: `${profile.firstName} ${profile.lastName}`,
      disabled: !profile.active,
    };
    if (typeof request.data.password === "string" && request.data.password !== "") {
      if (request.data.password.length < 8) {
        throw new HttpsError("invalid-argument", "La nueva contraseña debe tener al menos 8 caracteres.");
      }
      authUpdate.password = request.data.password;
    }
    await auth.updateUser(uid, authUpdate);
    const previousTrace = traceProfile(previous);
    const nextTrace = traceProfile(profile);
    if (previousTrace !== nextTrace) {
      profile.history = [
        {
          changedAt: Timestamp.now(),
          changedBy: callerUid,
          reason: "Actualización de datos personales, residencia o arriendo",
          summary: previousTrace,
        },
        ...((Array.isArray(previous.history) ? previous.history : []).slice(0, 49)),
      ];
    }
    await db.collection("users").doc(uid).set(profile, {merge: true});
    await enforcePrimary(uid, profile);
    await writeAudit(callerUid, "update", "user", uid, `Usuario actualizado: ${profile.firstName} ${profile.lastName}`);
    return {uid};
  }

  if (action === "delete") {
    if (uid === callerUid) {
      throw new HttpsError("failed-precondition", "No puedes eliminar tu propia cuenta.");
    }
    await ensureAdministratorRemains(uid, "resident", false);
    await auth.deleteUser(uid);
    const deletedProfile = await db.collection("users").doc(uid).get();
    await db.collection("users").doc(uid).delete();
    await writeAudit(callerUid, "delete", "user", uid, `Usuario eliminado: ${traceProfile(deletedProfile.data() || {})}`);
    return {uid};
  }

  throw new HttpsError("invalid-argument", "La acción solicitada no es válida.");
});

exports.recordActivity = onCall(async (request) => {
  if (!request.auth) {
    throw new HttpsError("unauthenticated", "Debes iniciar sesión.");
  }
  const action = requiredText(request.data && request.data.action, "La acción");
  const entityType = requiredText(request.data && request.data.entityType, "El tipo de entidad");
  const entityId = typeof request.data.entityId === "string" ? request.data.entityId : "";
  const summary = requiredText(request.data && request.data.summary, "El resumen");
  if (action !== "login") await requireAdministrator(request);
  await writeAudit(request.auth.uid, action, entityType, entityId, summary);
  return {ok: true};
});
