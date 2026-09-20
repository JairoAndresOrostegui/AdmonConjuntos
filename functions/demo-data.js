const DEMO_COMMUNITY_ID = "demo-residencial";
const DEMO_PASSWORD = "Demo01!";

const DEMO_ACCOUNTS = Object.freeze([
  {key: "system", email: "sys@demo.co", name: "Sofía Sistema", roles: ["system_admin", "community_admin"]},
  {key: "admin", email: "admin@demo.co", name: "Carlos Administrador", roles: ["community_admin"]},
  {key: "ana", email: "ana@demo.co", name: "Ana Propietaria", roles: ["owner", "resident", "board_member"]},
  {key: "leo", email: "leo@demo.co", name: "Leo Residente", roles: ["resident"]},
  {key: "vigilance", email: "vigi@demo.co", name: "Víctor Vigilancia", roles: ["vigilance"]},
]);

function demoDocuments(uids, timestamp) {
  const at = timestamp;
  const propertyIds = {
    system: [], admin: [], ana: ["apt-101", "parking-101"],
    leo: ["apt-202"], vigilance: ["gate-main"],
  };
  const docs = [];
  const add = (path, data) => docs.push({path, data});

  add(`communities/${DEMO_COMMUNITY_ID}`, {
    name: "Conjunto Residencial Bosques del Sol (DEMO)",
    address: "Carrera 20 # 45-60, Bucaramanga",
    deedNumber: "Escritura 1842 de 2018",
    propertyNumber: "300-987654",
    taxId: "901.234.567-8",
    currency: "COP", timezone: "America/Bogota", isDemo: true,
    status: "active", createdAt: at, updatedAt: at,
  });

  const roles = [
    ["resident", "Residente", ["payments.read", "events.respond", "meetings.read"]],
    ["owner", "Propietario", ["payments.read", "meetings.vote", "events.respond"]],
    ["community_admin", "Administrador", ["community.manage", "finance.manage", "users.manage"]],
    ["vigilance", "Vigilancia", ["attendance.scan", "visitors.manage"]],
    ["board_member", "Miembro de junta", ["meetings.manage", "reports.read"]],
  ];
  for (const [id, name, permissions] of roles) {
    add(`communities/${DEMO_COMMUNITY_ID}/roles/${id}`, {
      name, permissions, active: true,
      immutable: ["resident", "owner", "community_admin"].includes(id),
      createdAt: at,
    });
  }

  const nodes = [
    ["tower-a", null, "Torre A", "torre", "A", false, 0],
    ["floor-a1", "tower-a", "Piso 1", "piso", "A-1", false, 0],
    ["apt-101", "floor-a1", "Apartamento 101", "apartamento", "A-101", false, 0],
    ["apt-102", "floor-a1", "Apartamento 102", "apartamento", "A-102", false, 1],
    ["floor-a2", "tower-a", "Piso 2", "piso", "A-2", false, 1],
    ["apt-201", "floor-a2", "Apartamento 201", "apartamento", "A-201", false, 0],
    ["apt-202", "floor-a2", "Apartamento 202", "apartamento", "A-202", false, 1],
    ["tower-b", null, "Torre B", "torre", "B", false, 1],
    ["floor-b1", "tower-b", "Piso 1", "piso", "B-1", false, 0],
    ["apt-b101", "floor-b1", "Apartamento 101", "apartamento", "B-101", false, 0],
    ["common", null, "Zonas comunes", "zona", "ZC", true, 2],
    ["social-hall", "common", "Salón social", "salon", "SS", true, 0],
    ["pool", "common", "Piscina", "zona", "PISC", true, 1],
    ["gate-main", "common", "Portería principal", "porteria", "PORT", true, 2],
    ["parking", null, "Parqueaderos", "zona", "P", true, 3],
    ["parking-101", "parking", "Parqueadero 101", "parqueadero", "P-101", false, 0],
  ];
  for (const [id, parentId, name, kind, code, isCommonArea, order] of nodes) {
    add(`communities/${DEMO_COMMUNITY_ID}/propertyNodes/${id}`, {
      parentId, name, kind, code, isCommonArea, order, active: true,
      createdAt: at, createdBy: uids.system, updatedAt: at,
    });
  }

  for (const account of DEMO_ACCOUNTS) {
    const uid = uids[account.key];
    add(`users/${uid}`, {
      displayName: account.name, email: account.email, phone: "3000000000",
      documentType: "CC", documentNumber: `DEMO-${account.key}`,
      isDemo: true, updatedAt: at,
    });
    const membership = {
      communityId: DEMO_COMMUNITY_ID,
      communityName: "Bosques del Sol (DEMO)", roles: account.roles,
      propertyNodeIds: propertyIds[account.key], active: true,
      joinedAt: at, isDemo: true, qrToken: `demo-qr-${account.key}-v1`,
    };
    add(`users/${uid}/memberships/${DEMO_COMMUNITY_ID}`, membership);
    add(`communities/${DEMO_COMMUNITY_ID}/memberships/${uid}`, {
      ...membership, uid, displayName: account.name, email: account.email,
    });
  }

  add(`communities/${DEMO_COMMUNITY_ID}/organizations/administration`, {
    name: "Administración", type: "administration", parentId: null,
    managerUid: uids.admin, monthlyCost: 420000000, active: true, createdAt: at,
  });
  add(`communities/${DEMO_COMMUNITY_ID}/organizations/board`, {
    name: "Consejo de administración", type: "board", parentId: null,
    memberUids: [uids.ana, uids.admin], monthlyCost: 0, active: true, createdAt: at,
  });
  add(`communities/${DEMO_COMMUNITY_ID}/organizations/security`, {
    name: "Seguridad Centinela SAS", type: "security_company", parentId: null,
    memberUids: [uids.vigilance], monthlyCost: 850000000, active: true, createdAt: at,
  });
  add(`communities/${DEMO_COMMUNITY_ID}/organizations/gardening`, {
    name: "Jardinería", type: "contractor", parentId: "administration",
    monthlyCost: 120000000, active: true, createdAt: at,
  });

  add(`communities/${DEMO_COMMUNITY_ID}/accountingPeriods/2026-09`, {
    label: "Septiembre 2026", startsOn: "2026-09-01", endsOn: "2026-09-30",
    status: "open", createdAt: at,
  });
  const charges = [
    ["charge-ana-admin", uids.ana, "apt-101", "Cuota administración septiembre", 35000000, "published"],
    ["charge-ana-extra", uids.ana, "apt-101", "Cuota extraordinaria piscina", 12000000, "published"],
    ["charge-leo-admin", uids.leo, "apt-202", "Cuota administración septiembre", 35000000, "published"],
    ["charge-leo-fine", uids.leo, "apt-202", "Multa convivencia", 8000000, "draft"],
  ];
  for (const [id, debtorUid, propertyNodeId, concept, amount, status] of charges) {
    add(`communities/${DEMO_COMMUNITY_ID}/charges/${id}`, {
      debtorUid, propertyNodeId, concept, amount, balance: amount,
      currency: "COP", periodId: "2026-09", dueDate: "2026-09-30",
      status, createdAt: at,
    });
  }
  add(`communities/${DEMO_COMMUNITY_ID}/payments/pay-ana-001`, {
    payerUid: uids.ana, propertyNodeId: "apt-101", amount: 35000000,
    currency: "COP", status: "approved", provider: "demo",
    reference: "PAY-DEMO-001", applications: [{chargeId: "charge-ana-admin", amount: 35000000}],
    createdAt: at, approvedAt: at,
  });
  add(`communities/${DEMO_COMMUNITY_ID}/ledgerEntries/entry-pay-ana-debit`, {
    partyUid: uids.ana, propertyNodeId: "apt-101", account: "1105-bancos",
    debit: 35000000, credit: 0, transactionId: "pay-ana-001", createdAt: at,
  });
  add(`communities/${DEMO_COMMUNITY_ID}/ledgerEntries/entry-pay-ana-credit`, {
    partyUid: uids.ana, propertyNodeId: "apt-101", account: "1305-cartera",
    debit: 0, credit: 35000000, transactionId: "pay-ana-001", createdAt: at,
  });

  add(`communities/${DEMO_COMMUNITY_ID}/meetings/assembly-2026`, {
    title: "Asamblea ordinaria 2026", type: "general", status: "scheduled",
    startsAt: "2026-10-10T14:00:00-05:00", location: "Salón social",
    quorumRule: {basis: "ownership", minimumPercent: 51},
    invitedRoles: ["owner"], responsibleUid: uids.admin, createdAt: at,
  });
  add(`communities/${DEMO_COMMUNITY_ID}/meetings/board-sep`, {
    title: "Consejo de septiembre", type: "private", status: "completed",
    startsAt: "2026-09-15T18:00:00-05:00", location: "Administración",
    quorumRule: {basis: "attendees", minimumCount: 2},
    invitedRoles: ["board_member", "community_admin"], responsibleUid: uids.admin, createdAt: at,
  });

  add(`communities/${DEMO_COMMUNITY_ID}/events/halloween-2026`, {
    title: "Halloween infantil", type: "community_event", status: "published",
    startsAt: "2026-10-31T16:00:00-05:00", locationNodeId: "social-hall",
    budget: 180000000, audience: "all", createdBy: uids.admin, createdAt: at,
  });
  add(`communities/${DEMO_COMMUNITY_ID}/events/hall-booking-001`, {
    title: "Reserva cumpleaños Ana", type: "reservation", status: "confirmed",
    startsAt: "2026-10-03T15:00:00-05:00", locationNodeId: "social-hall",
    requesterUid: uids.ana, income: 15000000, deposit: 10000000, createdAt: at,
  });

  const assets = [
    ["chairs", "Sillas plásticas", "social-hall", 80, "available", 64000000],
    ["tables", "Mesas plegables", "social-hall", 12, "available", 18000000],
    ["pump", "Bomba de piscina", "pool", 1, "maintenance", 320000000],
    ["radio-01", "Radio de vigilancia", "gate-main", 2, "available", 24000000],
    ["bins", "Canecas de reciclaje", "common", 8, "available", 9600000],
  ];
  for (const [id, name, propertyNodeId, quantity, status, acquisitionCost] of assets) {
    add(`communities/${DEMO_COMMUNITY_ID}/inventory/${id}`, {
      name, propertyNodeId, quantity, status, acquisitionCost,
      currency: "COP", acquiredOn: "2026-01-15", createdAt: at,
    });
  }

  add(`communities/${DEMO_COMMUNITY_ID}/auditLogs/demo-reset`, {
    action: "demo.reset", entityId: DEMO_COMMUNITY_ID,
    actorUid: uids.system, changes: {seedVersion: 1}, createdAt: at,
  });
  return docs;
}

module.exports = {DEMO_ACCOUNTS, DEMO_COMMUNITY_ID, DEMO_PASSWORD, demoDocuments};
