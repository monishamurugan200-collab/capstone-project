-- Industrial Maintenance Copilot starter dataset
-- PostgreSQL 14+
-- IMPORTANT:
--   * Rows marked SIMULATED are invented for application testing, not factory records.
--   * Public vibration datasets are experimental measurements, not maintenance work orders.
--   * Do not use a generic bearing/part entry for procurement without OEM serial-number validation.
--   * Manufacturer part-number fields are NULL unless an exact, source-backed identifier is available.

BEGIN;

DROP TABLE IF EXISTS work_order_spares CASCADE;
DROP TABLE IF EXISTS work_orders CASCADE;
DROP TABLE IF EXISTS spare_parts CASCADE;
DROP TABLE IF EXISTS fault_codes CASCADE;
DROP TABLE IF EXISTS equipment CASCADE;
DROP TABLE IF EXISTS source_documents CASCADE;
DROP TABLE IF EXISTS dataset_sources CASCADE;

CREATE TABLE dataset_sources (
    source_id TEXT PRIMARY KEY,
    source_name TEXT NOT NULL,
    source_type TEXT NOT NULL CHECK (source_type IN
      ('REAL_EXPERIMENTAL_DATA','MANUFACTURER_DOCUMENT','OEM_CATALOG','SIMULATED_WORK_ORDERS')),
    publisher TEXT,
    source_url TEXT,
    licence_or_usage TEXT,
    provenance_note TEXT NOT NULL
);

CREATE TABLE equipment (
    equipment_id TEXT PRIMARY KEY,
    manufacturer TEXT NOT NULL,
    product_family TEXT NOT NULL,
    model_designation TEXT NOT NULL,
    motor_type TEXT NOT NULL,
    rated_power_kw NUMERIC(8,2),
    rated_voltage_v INTEGER,
    rated_speed_rpm INTEGER,
    frame_size TEXT,
    serial_number TEXT,
    site_code TEXT,
    provenance TEXT NOT NULL DEFAULT 'SIMULATED'
      CHECK (provenance IN ('OEM_REFERENCE','SIMULATED'))
);

CREATE TABLE fault_codes (
    fault_code TEXT PRIMARY KEY,
    fault_name TEXT NOT NULL,
    symptom_keywords TEXT[] NOT NULL,
    likely_causes TEXT[] NOT NULL,
    safety_severity TEXT NOT NULL CHECK (safety_severity IN ('LOW','MEDIUM','HIGH','CRITICAL')),
    diagnosis_note TEXT
);

CREATE TABLE work_orders (
    work_order_id TEXT PRIMARY KEY,
    equipment_id TEXT NOT NULL REFERENCES equipment(equipment_id),
    opened_at TIMESTAMP NOT NULL,
    closed_at TIMESTAMP,
    reported_symptom TEXT NOT NULL,
    observed_condition TEXT,
    fault_code TEXT REFERENCES fault_codes(fault_code),
    root_cause TEXT,
    corrective_action TEXT,
    outcome TEXT,
    downtime_hours NUMERIC(8,2),
    technician_notes TEXT,
    provenance TEXT NOT NULL CHECK (provenance IN ('REAL_PUBLIC_EXPERIMENT','SIMULATED')),
    source_id TEXT REFERENCES dataset_sources(source_id)
);

CREATE TABLE spare_parts (
    spare_id TEXT PRIMARY KEY,
    manufacturer TEXT NOT NULL,
    part_description TEXT NOT NULL,
    manufacturer_part_number TEXT,
    oem_catalog_product_id TEXT,
    compatible_family TEXT,
    compatibility_status TEXT NOT NULL CHECK
      (compatibility_status IN ('VERIFIED_FOR_LISTED_MODEL','VERIFY_BY_SERIAL_NUMBER','GENERIC_REFERENCE_ONLY')),
    source_id TEXT REFERENCES dataset_sources(source_id),
    source_note TEXT
);

CREATE TABLE work_order_spares (
    work_order_id TEXT REFERENCES work_orders(work_order_id),
    spare_id TEXT REFERENCES spare_parts(spare_id),
    quantity NUMERIC(8,2) NOT NULL DEFAULT 1,
    PRIMARY KEY (work_order_id, spare_id)
);

CREATE TABLE source_documents (
    document_id TEXT PRIMARY KEY,
    manufacturer TEXT,
    product_family TEXT,
    document_title TEXT NOT NULL,
    document_type TEXT NOT NULL,
    document_id_or_revision TEXT,
    source_url TEXT NOT NULL,
    ingestion_status TEXT NOT NULL DEFAULT 'TO_DOWNLOAD'
      CHECK (ingestion_status IN ('TO_DOWNLOAD','DOWNLOADED','PARSED','EMBEDDED')),
    notes TEXT
);

INSERT INTO dataset_sources VALUES
('LENZE_MB','Lenze Motor Bearing Fault Dataset','REAL_EXPERIMENTAL_DATA','Lenze Data Analytics',
 'https://zenodo.org/records/14762423','Check Zenodo record terms and cite Lenze dataset',
 '3.2 GB experimental motor-bearing test-bench dataset; not factory work orders.'),
('CWRU','Case Western Reserve University Bearing Data Center','REAL_EXPERIMENTAL_DATA','Case Western Reserve University',
 'https://engineering.case.edu/bearingdatacenter/download-data-file','Check original dataset terms and cite CWRU',
 'Motor bearing test data with vibration signals, RPM, normal and seeded bearing faults.'),
('PADERBORN','Paderborn University Bearing DataCenter','REAL_EXPERIMENTAL_DATA','Paderborn University',
 'https://mb.uni-paderborn.de/kat/forschung/bearing-datacenter/data-sets-and-download','CC BY-NC 4.0',
 'Motor-current and vibration data; includes naturally and artificially damaged bearings. Non-commercial academic use.'),
('NASA_IMS','NASA IMS Bearing Dataset','REAL_EXPERIMENTAL_DATA','University of Cincinnati / NASA PCoE',
 'https://www.nasa.gov/intelligent-systems-division/discovery-and-systems-health/pcoe/pcoe-data-set-repository/','Cite dataset source',
 'Experimental bearing run-to-failure data.'),
('SIM_MANUAL','Siemens SIMOTICS SD operating instructions','MANUFACTURER_DOCUMENT','Siemens',
 'https://support.industry.siemens.com/dl/files/870/109756870/att_946807/v1/Operating_Instructions_SIMOTICS_SD_en_en-US.pdf','Manufacturer documentation; respect terms',
 'SIMOTICS SD 1LE5 / 1PC4 AH 400/450 operating instructions, 04/2020.'),
('ABB_MANUAL','ABB IEC low-voltage motor manuals','MANUFACTURER_DOCUMENT','ABB',
 'https://www.abb.com/gb/en/areas/motion/motors-generators/low-voltage-motors/iec-low-voltage-motors/iec-lv-manuals','Manufacturer documentation; respect terms',
 'ABB low-voltage motor installation, operation, maintenance and safety manual 3GZF500730-85.'),
('WEG_MANUAL','WEG General Manual of Electric Motors','MANUFACTURER_DOCUMENT','WEG',
 'https://www.emri.nl/wp-content/uploads/2024/01/108WEG-general-manual-of-electric-motors-1.pdf','Prefer current official WEG download for production use',
 'Publicly accessible copy; contains W22 exploded view and spare-parts guidance.'),
('WEG_CATALOG','WEG W21/W22 flange product listing','OEM_CATALOG','WEG',
 'https://www.weg.net/catalog/weg/US/pt/Partes-e-Pe%C3%A7as/Motores/Flange-FF-%28Metric%29/Flange-FF-215---W21-W22---Rolamento-206---V%27Ring/p/11520420','OEM product listing; compatibility must be checked',
 'Official product listing: FF-215 flange assembly, W21/W22 line, bearing 206, V-ring; catalog product ID 11520420.'),
('SIMULATED_WO','Capstone synthetic work-order seed records','SIMULATED_WORK_ORDERS','OpenAI-generated starter examples',
 NULL,'Synthetic examples; not real maintenance history',
 'Use only for pipeline development, SQL retrieval and demo testing; label as simulated in UI.');

INSERT INTO equipment VALUES
('MTR-SIE-001','Siemens','SIMOTICS SD','1LE5 reference family','Three-phase induction motor',15,415,1475,'160L',NULL,'PLANT-A','OEM_REFERENCE'),
('MTR-ABB-001','ABB','IEC Low Voltage','Process performance reference family','Three-phase induction motor',15,415,1475,'160M',NULL,'PLANT-B','OEM_REFERENCE'),
('MTR-WEG-001','WEG','W22','W22 reference family','Three-phase induction motor',15,415,1475,'160M',NULL,'PLANT-C','OEM_REFERENCE');

INSERT INTO fault_codes VALUES
('BRG-TEMP','Bearing overheating',ARRAY['hot bearing','high bearing temperature','grease smell'],
 ARRAY['insufficient lubrication','over-greasing','bearing wear','misalignment'], 'HIGH',
 'Check temperature trend, lubrication history, load and alignment; follow the exact motor manual.'),
('VIB-HIGH','Excessive vibration',ARRAY['high vibration','abnormal vibration','machine shaking'],
 ARRAY['bearing damage','misalignment','soft foot','unbalance','looseness'], 'HIGH',
 'Compare vibration by direction and operating condition; do not diagnose from a single overall RMS value.'),
('WIND-IR','Low winding insulation resistance',ARRAY['low megger value','insulation resistance low','earth leakage'],
 ARRAY['moisture','contamination','insulation ageing','cable fault'], 'CRITICAL',
 'Electrical testing must be performed by qualified personnel with isolation and discharge procedures.'),
('MTR-OVH','Motor overheating',ARRAY['motor hot','thermal trip','high stator temperature'],
 ARRAY['overload','blocked cooling','low voltage','phase imbalance','frequent starts'], 'HIGH',
 'Check nameplate duty, load, ventilation, voltage/current balance and ambient conditions.'),
('NOISE','Abnormal motor noise',ARRAY['rattling','grinding','whining','bearing noise'],
 ARRAY['bearing damage','fan contact','loose mounting','coupling issue'], 'MEDIUM',
 'Stop and isolate if there is severe grinding, smoke, rapid temperature rise or mechanical instability.'),
('START-FAIL','Motor fails to start',ARRAY['does not start','trips on start','starter fault'],
 ARRAY['supply issue','overload relay','contactor fault','winding fault','mechanical jam'], 'HIGH',
 'Electrical diagnosis requires lockout/tagout and a qualified technician.');

-- All work orders below are SIMULATED examples for capstone development.
INSERT INTO work_orders VALUES
('WO-0001','MTR-SIE-001','2025-01-08 08:30','2025-01-08 13:00','Drive-end bearing temperature rising',
 'DE bearing housing measured hotter than recent baseline; vibration trend also increased','BRG-TEMP',
 'Possible lubrication degradation; bearing condition requires inspection',
 'Isolated motor; inspected lubrication condition and bearing; relubricated per verified model instructions',
 'Temperature monitored after restart; follow-up inspection scheduled',4.5,
 'SIMULATED: Confirm grease type and quantity from exact motor variant manual before action.','SIMULATED','SIMULATED_WO'),
('WO-0002','MTR-SIE-001','2025-01-19 10:00','2025-01-19 15:30','High axial vibration after coupling work',
 'Axial vibration increased after coupling replacement','VIB-HIGH',
 'Suspected coupling misalignment',
 'Checked soft foot and performed laser alignment',
 'Vibration reduced on post-maintenance check',5.5,
 'SIMULATED: Record before/after vibration values and alignment tolerances from OEM procedure.','SIMULATED','SIMULATED_WO'),
('WO-0003','MTR-SIE-001','2025-02-04 06:45','2025-02-04 09:00','Motor trips on thermal overload',
 'Current above expected operating baseline on all phases','MTR-OVH',
 'Possible driven-load overload',
 'Checked driven equipment and compared current with nameplate rating',
 'Load issue referred to process team',2.25,
 'SIMULATED: Do not increase overload setting without engineering approval.','SIMULATED','SIMULATED_WO'),
('WO-0004','MTR-SIE-001','2025-02-17 14:00','2025-02-17 18:00','Grinding noise from fan end',
 'Noise localised near fan cover','NOISE',
 'Possible fan contact or bearing issue',
 'Isolated motor; inspected fan, cover clearance and bearing condition',
 'Loose fan cover corrected; monitored after restart',4,
 'SIMULATED: Inspect only after isolation and safe access.','SIMULATED','SIMULATED_WO'),
('WO-0005','MTR-SIE-001','2025-03-03 09:00','2025-03-03 17:00','Insulation resistance below site threshold',
 'Low insulation resistance reading reported during planned shutdown','WIND-IR',
 'Moisture or contamination suspected; root cause not confirmed',
 'Electrical team isolated motor, tested cable separately and followed approved drying/inspection process',
 'Retest required before return to service',8,
 'SIMULATED: No numeric acceptance threshold supplied; use site standard and OEM instructions.','SIMULATED','SIMULATED_WO'),
('WO-0006','MTR-ABB-001','2025-01-11 07:00','2025-01-11 11:00','ABB motor vibration increased over two weeks',
 'Horizontal vibration elevated; temperature normal','VIB-HIGH',
 'Possible bearing wear or mounting looseness',
 'Checked foundation bolts, soft foot and bearing vibration spectrum',
 'Mounting corrected; condition monitoring continued',4,
 'SIMULATED: Spectrum interpretation is illustrative, not a confirmed fault diagnosis.','SIMULATED','SIMULATED_WO'),
('WO-0007','MTR-ABB-001','2025-01-26 12:00','2025-01-26 16:30','Bearing temperature high after greasing',
 'Temperature increased shortly after lubrication','BRG-TEMP',
 'Possible over-greasing',
 'Reviewed lubrication record and checked purge path under approved procedure',
 'Temperature trend returned toward baseline',4.5,
 'SIMULATED: Confirm grease type, quantity and interval for exact bearing arrangement.','SIMULATED','SIMULATED_WO'),
('WO-0008','MTR-ABB-001','2025-02-09 08:00','2025-02-09 12:00','Motor overheats at high process load',
 'Current rises with process throughput; cooling air path partly obstructed','MTR-OVH',
 'Restricted cooling airflow combined with high load',
 'Cleaned external cooling path and requested process load review',
 'Temperature reduced during monitored run',4,
 'SIMULATED: Verify permitted ambient temperature and duty from nameplate/manual.','SIMULATED','SIMULATED_WO'),
('WO-0009','MTR-ABB-001','2025-02-22 09:30','2025-02-22 15:00','Motor does not start',
 'Starter indicates overload trip; shaft rotation not yet checked','START-FAIL',
 'Undetermined; electrical and mechanical checks pending',
 'Qualified electrician isolated supply and checked starter, protection and driven load',
 'Fault isolated to external starter circuit in this example',5.5,
 'SIMULATED: Never attempt repeated starts before cause is identified.','SIMULATED','SIMULATED_WO'),
('WO-0010','MTR-ABB-001','2025-03-12 07:30','2025-03-12 13:30','Noise and vibration after bearing replacement',
 'Vibration higher than baseline after assembly','VIB-HIGH',
 'Possible fitment or alignment issue',
 'Checked bearing installation records, coupling alignment and end-shield seating',
 'Rework and post-repair measurement required',6,
 'SIMULATED: Bearing type must match motor rating plate and OEM-approved configuration.','SIMULATED','SIMULATED_WO'),
('WO-0011','MTR-WEG-001','2025-01-06 08:00','2025-01-06 12:00','W22 motor has abnormal bearing noise',
 'Noise appears during coast-down as well as steady operation','NOISE',
 'Bearing damage suspected',
 'Isolated motor and arranged bearing inspection by authorised service personnel',
 'Bearing replacement recommended after confirmation',4,
 'SIMULATED: Use motor designation, code and serial number for parts enquiry.','SIMULATED','SIMULATED_WO'),
('WO-0012','MTR-WEG-001','2025-01-21 13:00','2025-01-21 17:30','Motor running hot after washdown',
 'Moisture suspected near terminal box; insulation test requested','WIND-IR',
 'Moisture ingress suspected; unconfirmed',
 'Isolated motor; inspected seals and terminal box; electrical tests assigned to qualified team',
 'Held out of service pending test result',4.5,
 'SIMULATED: Follow ingress-protection and electrical safety instructions for exact model.','SIMULATED','SIMULATED_WO'),
('WO-0013','MTR-WEG-001','2025-02-02 06:00','2025-02-02 10:00','High vibration at motor feet',
 'Vibration reduced temporarily after bolt tightening','VIB-HIGH',
 'Loose mounting or soft foot suspected',
 'Checked baseplate, shims, hold-down bolts and alignment',
 'Mounting corrected; repeat measurements requested',4,
 'SIMULATED: Record vibration values and measurement locations.','SIMULATED','SIMULATED_WO'),
('WO-0014','MTR-WEG-001','2025-02-18 11:00','2025-02-18 16:00','Motor thermal protection trips intermittently',
 'Trips correlate with high load periods','MTR-OVH',
 'Possible overload or cooling issue',
 'Reviewed current trend, fan condition, ambient temperature and driven load',
 'Monitoring and process review initiated',5,
 'SIMULATED: Compare current to nameplate and approved protection coordination.','SIMULATED','SIMULATED_WO'),
('WO-0015','MTR-WEG-001','2025-03-07 09:00','2025-03-07 14:00','Replacement flange requested for W22 motor',
 'Existing flange dimensions and motor serial number not yet captured',NULL,
 'Part compatibility not yet established',
 'Captured request for nameplate and dimensional verification before ordering',
 'Procurement blocked pending OEM compatibility check',5,
 'SIMULATED: WEG catalog listing 11520420 is an FF-215 W21/W22 flange assembly; do not assume fitment.','SIMULATED','SIMULATED_WO');

-- Generic spare categories are intentionally marked for serial/model verification.
INSERT INTO spare_parts VALUES
('SP-BRG-001','Siemens','Drive-end rolling bearing',NULL,NULL,'SIMOTICS SD','VERIFY_BY_SERIAL_NUMBER','SIM_MANUAL',
 'Bearing designation must be read from the exact motor documentation/nameplate or OEM parts lookup.'),
('SP-FAN-001','Siemens','External cooling fan',NULL,NULL,'SIMOTICS SD','VERIFY_BY_SERIAL_NUMBER','SIM_MANUAL',
 'Confirm frame size, fan material and exact motor variant.'),
('SP-SEAL-001','ABB','Bearing seal / V-ring',NULL,NULL,'ABB IEC LV','VERIFY_BY_SERIAL_NUMBER','ABB_MANUAL',
 'Confirm motor frame, bearing arrangement and product code with ABB.'),
('SP-BRG-002','ABB','Rolling bearing',NULL,NULL,'ABB IEC LV','VERIFY_BY_SERIAL_NUMBER','ABB_MANUAL',
 'ABB instructs users not to change bearing types from those specified for the motor.'),
('SP-FAN-002','WEG','Cooling fan',NULL,NULL,'WEG W22','VERIFY_BY_SERIAL_NUMBER','WEG_MANUAL',
 'Confirm complete motor designation, code and serial number with WEG authorised service.'),
('SP-FLG-001','WEG','Flange FF-215 assembly for W21/W22; bearing 206; V-ring','FLF-IM100-AL-UBC','11520420','WEG W21/W22','VERIFY_BY_SERIAL_NUMBER','WEG_CATALOG',
 'Exact official catalog listing exists; compatibility with a particular motor still requires verification.'),
('SP-GREASE-001','MULTI-OEM','Motor bearing grease',NULL,NULL,'Not universal','GENERIC_REFERENCE_ONLY','SIM_MANUAL',
 'Do not assume grease compatibility; use the exact OEM/bearing specification.');

INSERT INTO work_order_spares VALUES
('WO-0001','SP-BRG-001',1),
('WO-0004','SP-FAN-001',1),
('WO-0007','SP-BRG-002',1),
('WO-0011','SP-BRG-002',1),
('WO-0015','SP-FLG-001',1);

INSERT INTO source_documents VALUES
('DOC-SIE-001','Siemens','SIMOTICS SD','SIMOTICS SD 1LE5 / 1PC4 AH 400/450 Operating Instructions','Operating manual','04/2020',
 'https://support.industry.siemens.com/dl/files/870/109756870/att_946807/v1/Operating_Instructions_SIMOTICS_SD_en_en-US.pdf','TO_DOWNLOAD',
 'Contains maintenance and spare-parts sections; check exact motor applicability.'),
('DOC-ABB-001','ABB','IEC Low Voltage Motors','Installation, operation, maintenance and safety manual','Operating manual','3GZF500730-85',
 'https://www.abb.com/gb/en/areas/motion/motors-generators/low-voltage-motors/iec-low-voltage-motors/iec-lv-manuals','TO_DOWNLOAD',
 'Download the current English manual from ABB documentation hub.'),
('DOC-ABB-002','ABB','Process Performance Motors','Low voltage Process performance motors catalogue','Product catalogue','9AKK105944 EN 06-2018',
 'https://library.e.abb.com/public/e4048facd0e24140ac9963a1a841f40a/Process%20perf%209AKK105944%20EN%2006-2018%20LR.pdf','TO_DOWNLOAD',
 'Product family catalogue; not a substitute for the exact motor manual.'),
('DOC-WEG-001','WEG','W22','General Manual of Electric Motors','Operating manual','Verify current revision',
 'https://www.weg.net/','TO_DOWNLOAD',
 'Find current manual through WEG download center; public mirror used for initial research only.'),
('DOC-WEG-002','WEG','W21/W22','FF-215 flange assembly product listing','OEM spare-parts listing','Product 11520420',
 'https://www.weg.net/catalog/weg/US/en/Electric-Motors','TO_DOWNLOAD',
 'Catalog example; confirm regional catalog and compatibility.'));

COMMIT;

-- Useful Hybrid RAG retrieval queries
-- 1. Similar historical incidents for a given equipment model / symptom:
-- SELECT wo.*, e.manufacturer, e.model_designation
-- FROM work_orders wo JOIN equipment e USING (equipment_id)
-- WHERE e.manufacturer ILIKE '%ABB%'
--   AND (wo.reported_symptom ILIKE '%vibration%' OR wo.observed_condition ILIKE '%vibration%')
-- ORDER BY wo.opened_at DESC;

-- 2. Fault history and parts used:
-- SELECT wo.work_order_id, wo.root_cause, wo.corrective_action, sp.part_description,
--        sp.manufacturer_part_number, sp.compatibility_status
-- FROM work_orders wo
-- LEFT JOIN work_order_spares wos USING (work_order_id)
-- LEFT JOIN spare_parts sp USING (spare_id)
-- WHERE wo.equipment_id = 'MTR-WEG-001';

-- 3. Filter out synthetic records when evaluating against public real data:
-- SELECT * FROM work_orders WHERE provenance = 'REAL_PUBLIC_EXPERIMENT';
-- Note: raw CWRU / Paderborn / Lenze measurements should be loaded into separate
-- telemetry/measurement tables; they are not work-order records.


-- Optional telemetry metadata/features layer.
-- Store raw high-frequency waveforms in object storage (S3/Azure Blob/local files);
-- store file pointers and derived features here rather than millions of samples per SQL row.
CREATE TABLE IF NOT EXISTS measurement_runs (
    measurement_run_id TEXT PRIMARY KEY,
    source_id TEXT NOT NULL REFERENCES dataset_sources(source_id),
    equipment_id TEXT REFERENCES equipment(equipment_id),
    dataset_asset_name TEXT NOT NULL,
    measurement_location TEXT,
    operating_condition TEXT,
    fault_label TEXT,
    sampling_rate_hz INTEGER,
    raw_file_uri TEXT,
    provenance TEXT NOT NULL DEFAULT 'REAL_EXPERIMENTAL_DATA'
      CHECK (provenance IN ('REAL_EXPERIMENTAL_DATA','SIMULATED')),
    notes TEXT
);

CREATE TABLE IF NOT EXISTS measurement_features (
    feature_id BIGSERIAL PRIMARY KEY,
    measurement_run_id TEXT NOT NULL REFERENCES measurement_runs(measurement_run_id),
    window_start_seconds NUMERIC(14,6),
    window_duration_seconds NUMERIC(12,6),
    sensor_type TEXT NOT NULL,
    sensor_location TEXT,
    rms NUMERIC(18,8),
    peak NUMERIC(18,8),
    kurtosis NUMERIC(18,8),
    crest_factor NUMERIC(18,8),
    temperature_c NUMERIC(10,4),
    motor_current_a NUMERIC(12,5),
    motor_speed_rpm NUMERIC(12,3),
    load_nm NUMERIC(12,4),
    label TEXT,
    provenance TEXT NOT NULL DEFAULT 'REAL_EXPERIMENTAL_DATA'
      CHECK (provenance IN ('REAL_EXPERIMENTAL_DATA','SIMULATED'))
);

CREATE INDEX IF NOT EXISTS idx_work_orders_equipment_date
    ON work_orders(equipment_id, opened_at DESC);
CREATE INDEX IF NOT EXISTS idx_work_orders_fault_code
    ON work_orders(fault_code);
CREATE INDEX IF NOT EXISTS idx_measurement_features_run
    ON measurement_features(measurement_run_id);
