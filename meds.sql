CREATE TABLE IF NOT EXISTS warni_meds (
  name VARCHAR(50) PRIMARY KEY,
  label VARCHAR(100) NOT NULL,
  duration INT NOT NULL DEFAULT 60,
  min_needs INT NOT NULL DEFAULT 0,
  cooldown INT NOT NULL DEFAULT 5,
  overdose INT NOT NULL DEFAULT 0,
  ko_risk FLOAT NOT NULL DEFAULT 0,
  enabled TINYINT(1) NOT NULL DEFAULT 1
);

CREATE TABLE IF NOT EXISTS warni_med_effects (
  med_name VARCHAR(50) NOT NULL,
  effect VARCHAR(50) NOT NULL,     -- pain, shock, thirst, stamina, etc.
  value FLOAT NOT NULL DEFAULT 0,
  PRIMARY KEY (med_name, effect),
  FOREIGN KEY (med_name) REFERENCES warni_meds(name) ON DELETE CASCADE
);


INSERT INTO items (name,label,type,weight,stackable,usable,image,metadata)
VALUES
('med_anodyne_01','Anodyne-A 100','medical',0.05,1,1,'consumable_med_medicine.png',
 JSON_OBJECT('med', JSON_OBJECT(
   'duration',300,'cooldown',10,'minNeeds',10,'overdose',4,'koRisk',0.00,
   'effects', JSON_OBJECT('pain',-15,'shock',0,'hunger',0,'thirst',0)
 ))),

('med_stabilyn_01','Stabilyn-S 50','medical',0.07,1,1,'consumable_med_medicine.png',
 JSON_OBJECT('med', JSON_OBJECT(
   'duration',240,'cooldown',15,'minNeeds',12,'overdose',3,'koRisk',0.06,
   'effects', JSON_OBJECT('pain',-8,'shock',-22)
 ))),

('med_coaguloseal_01','CoaguloSeal C2','medical',0.10,1,1,'consumable_med_medicine.png',
 JSON_OBJECT('med', JSON_OBJECT(
   'duration',45,'cooldown',6,'minNeeds',0,'overdose',0,'koRisk',0.00,
   'effects', JSON_OBJECT('bleed',-2,'pain',-5)
 ))),

('med_flexisplint_01','FlexiSplint FS-1','medical',0.20,1,1,'consumable_med_medicine.png',
 JSON_OBJECT('med', JSON_OBJECT(
   'duration',60,'cooldown',10,'minNeeds',0,'overdose',0,'koRisk',0.00,
   'effects', JSON_OBJECT('fracture',-1,'pain',-5)
 ))),

('med_vigorstat_01','Vigorstat V1','medical',0.08,1,1,'consumable_med_medicine.png',
 JSON_OBJECT('med', JSON_OBJECT(
   'duration',180,'cooldown',20,'minNeeds',15,'overdose',2,'koRisk',0.10,
   'effects', JSON_OBJECT('stamina',1.20,'thirst',-8,'crash',1)
 )));
