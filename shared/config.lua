Config = Config or {}

-- ===================== ÉCONOMIE =====================
Config.StartingMoney = 150
Config.StartingBank  = 250

-- Payday (géré par server/salary.lua avec job + grade)
Config.PaydayMinutes = 45            -- ⏰ toutes les 45 minutes
Config.PaydayTarget  = "bank"        -- "bank" ou "money"

-- Plafonds anti-abus
Config.MoneyMax = 5000
Config.BankMax  = 600000

-- ⚠️ Jobs/Grades/Salaires
-- On NE les met plus ici si tu utilises:
--  - server/job_cache.lua (charge warni_jobs + warni_job_grades en cache)
--  - server/jobs.lua (Warni.SetJob)
-- Donc on retire Config.Jobs.

-- ===================== HUD / NUI =====================
-- ===================== NEEDS HARDCORE =====================
Config.Needs = {
  TickMs = 5000,

  Critical = 10,   -- <10 : fatigue + malus
  Danger   = 5,    -- <=5 : risque d’évanouissement
  KO       = 0,    -- ==0 : KO garanti

  KOChanceBelowDanger = 0.12, -- 12% par tick si hunger<=5 ou thirst<=5
  KODurationSecDanger = 12,
  KODurationSecZero   = 25,

  -- malus
  StaminaMultCritical = 0.75,
  StaminaMultDanger   = 0.55,
}

-- ===================== INJURY HARDCORE =====================
Config.Injury = {
  -- anti-spam
  ClientRateMs = 250,
  ServerRateMs = 250,

  -- tick médical
  TickMs = 5000,

  -- sang (ml)
  BloodMax   = 5000,
  BloodKO    = 2500, -- KO possible dessous
  BloodDeath = 1500, -- à toi: mort/KO long

  BloodLoss = {
    venous =   { [1]=10, [2]=25, [3]=45,  [4]=70,  [5]=100 },
    arterial = { [1]=35, [2]=70, [3]=120, [4]=180, [5]=250 },
  },

  -- douleur / choc
  PainFromDmg = 0.65,
  ShockFromDmg = 0.20,
  PainDecayPerTick = 1,
  ShockDecayPerTick = 1,

  KOShock = 85,
  KODurationSec = 60,

  -- blackout tête
  HeadBlackoutMinDmg = 25,
  HeadBlackoutChance = 0.12,
  HeadBlackoutSec = 6,

  -- fractures
  FractureMinDmg = 28,
  FractureLimpSpeed = { [1]=0.80, [2]=0.65 },
  FractureArmAimShake = { [1]=0.25, [2]=0.40 },

  -- boiter
  LimpThreshold = 35,
  LimpSpeed = 0.90,

  -- bloc sprint
  ChestSprintBlockDmg   = 55,
  AbdomenSprintBlockDmg = 60,

  -- aggravation si tu forces (phase 2, déjà prévu)
  Overuse = {
    SprintFractureExtraPain = 2,
    SprintBleedWorsenChance = 0.15
  },
}


-- ===================== SPAWN =====================
Config.DefaultSpawn = {
  x = -1037.52,
  y = -2737.82,
  z = 20.17,
  h = 330.0
}
