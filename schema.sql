-- =====================================================================
-- WellCareCorp Enterprise Database: Schema (Oracle)
-- MIS 531 Enterprise Data Management, University of Arizona (Fall 2026)
--
-- 38 tables with primary/foreign keys, CHECK constraints, a sequence,
-- and triggers. Tables are created in dependency order, so the script
-- can be run top to bottom in Oracle (SQL Developer / SQL*Plus).
-- =====================================================================

-- TABLE 1: EMPLOYEES

CREATE TABLE EMPLOYEES (
    employeeID   CHAR(9)      CONSTRAINT emp_pk PRIMARY KEY,
    firstName    VARCHAR(25) NOT NULL,
    lastName     VARCHAR(25) NOT NULL,
    gender       CHAR(1),
    DOB          DATE,
    age          NUMBER(2,0),
    SSN          CHAR(9)      CONSTRAINT emp_ssn_uq UNIQUE,
    empStreet    VARCHAR(50) NOT NULL,
    empCity      VARCHAR(30) NOT NULL,
    empState     CHAR(2)      NOT NULL,
    empZip       CHAR(5),
    hireDate     DATE,
    wageType     VARCHAR(6),
    payRate      NUMBER(9,2),
    CONSTRAINT emp_gender_chk   CHECK (gender IN ('M','F','O')),
    CONSTRAINT emp_age_chk      CHECK (age >= 18),
    CONSTRAINT emp_wagetype_chk CHECK (wageType IN ('salary','hourly')),
    CONSTRAINT emp_payrate_chk CHECK (payRate > 0)
);

CREATE OR REPLACE TRIGGER EMPLOYEE_DOB_CHECK
BEFORE INSERT OR UPDATE OF DOB
ON EMPLOYEES
FOR EACH ROW
BEGIN
    IF :NEW.DOB > SYSDATE THEN
    RAISE_APPLICATION_ERROR(-20004, 'Invalid: DOB cannot be in the future.');
    END IF;
END;
/

-- TABLE 2: MANAGER

CREATE TABLE MANAGER (
    employeeID         CHAR(9)      CONSTRAINT mgr_pk PRIMARY KEY
                                    CONSTRAINT mgr_emp_fk REFERENCES EMPLOYEES(employeeID) ON DELETE CASCADE,
    yearsOfExperience NUMBER(2,0),
    CONSTRAINT mgr_years_chk CHECK (yearsOfExperience >= 0)
);

-- TABLE 3: REGIONAL_MANAGER

CREATE TABLE REGIONAL_MANAGER (
    employeeID CHAR(9) CONSTRAINT rm_pk PRIMARY KEY
                         CONSTRAINT rm_mgr_fk REFERENCES MANAGER(employeeID) ON DELETE CASCADE
);

-- TABLE 4: BRAND_MANAGER

CREATE TABLE BRAND_MANAGER (
    employeeID CHAR(9) CONSTRAINT bm_pk PRIMARY KEY
                         CONSTRAINT bm_mgr_fk REFERENCES MANAGER(employeeID) ON DELETE CASCADE
);

-- TABLE 5: PRODUCT_LINE_MANAGER

CREATE TABLE PRODUCT_LINE_MANAGER (
    employeeID CHAR(9) CONSTRAINT plm_pk PRIMARY KEY
                         CONSTRAINT plm_mgr_fk REFERENCES MANAGER(employeeID) ON DELETE CASCADE
);

-- TABLE 6: REGION

CREATE TABLE REGION (
    regionID           NUMBER(3,0) CONSTRAINT region_pk PRIMARY KEY,
    regionName         VARCHAR(25) NOT NULL,
    regionLocation     VARCHAR(30),
    regionalManagerID CHAR(9)       CONSTRAINT region_rm_fk REFERENCES REGIONAL_MANAGER(employeeID)
                                    CONSTRAINT region_rm_uq UNIQUE,
    CONSTRAINT region_id_chk CHECK (regionID > 0)
);

-- TABLE 7: BRANCH

CREATE TABLE BRANCH (
    branchNumber VARCHAR(5)    CONSTRAINT branch_pk PRIMARY KEY,
    branchName    CHAR(30)     NOT NULL,
    branchSize    NUMBER(5,0),
    branchState   CHAR(2)      NOT NULL,
    CONSTRAINT branch_size_chk CHECK (branchSize > 0)
);

-- TABLE 8: MAIN_BRANCH

CREATE TABLE MAIN_BRANCH (
    branchNumber VARCHAR(5)      CONSTRAINT mainbr_pk PRIMARY KEY
                                 CONSTRAINT mainbr_branch_fk REFERENCES BRANCH(branchNumber) ON DELETE CASCADE,
    regionID      NUMBER(3,0)    CONSTRAINT mainbr_region_fk REFERENCES REGION(regionID)
);

-- TABLE 9: LOCAL_BRANCH

CREATE TABLE LOCAL_BRANCH (
    branchNumber      VARCHAR(5)    CONSTRAINT localbr_pk PRIMARY KEY
                                    CONSTRAINT localbr_branch_fk REFERENCES BRANCH(branchNumber) ON DELETE CASCADE,
    mainBranchNumber   VARCHAR(5)   CONSTRAINT localbr_main_fk REFERENCES MAIN_BRANCH(branchNumber)
);

-- TABLE 10: BRANCH_MANAGER

CREATE TABLE BRANCH_MANAGER (
    employeeID    CHAR(9)     CONSTRAINT brmgr_pk PRIMARY KEY
                              CONSTRAINT brmgr_mgr_fk REFERENCES MANAGER(employeeID) ON DELETE CASCADE,
    branchNumber VARCHAR(5) CONSTRAINT brmgr_branch_fk REFERENCES BRANCH(branchNumber)
);

-- TABLE 11: CLIENT_SERVICE_REPRESENTATIVE

CREATE TABLE CLIENT_SERVICE_REPRESENTATIVE (
    employeeID      CHAR(9)      CONSTRAINT csr_pk PRIMARY KEY
                                 CONSTRAINT csr_emp_fk REFERENCES EMPLOYEES(employeeID) ON DELETE CASCADE,
    commissionRate NUMBER(4,3),
    seniorityRank   NUMBER(2,0),
    bonusEligible   CHAR(1),
    status          VARCHAR(10),
    tenure          NUMBER(2,0),
    branchNumber    VARCHAR(5)   CONSTRAINT csr_branch_fk REFERENCES BRANCH(branchNumber),
    CONSTRAINT csr_commission_chk CHECK (commissionRate >= 0),
    CONSTRAINT csr_seniority_chk CHECK (seniorityRank > 0),
    CONSTRAINT csr_bonus_chk      CHECK (bonusEligible IN ('Y','N')),
    CONSTRAINT csr_status_chk     CHECK (status IN ('trainee','full-time')),
    CONSTRAINT csr_tenure_chk     CHECK (tenure >= 0)
);

-- TABLE 12: FUNCTIONAL_PERSONNEL

CREATE TABLE FUNCTIONAL_PERSONNEL (
    employeeID        CHAR(9)      CONSTRAINT fp_pk PRIMARY KEY
                                    CONSTRAINT fp_emp_fk REFERENCES EMPLOYEES(employeeID) ON DELETE CASCADE,
    functionalArea    VARCHAR(13) NOT NULL,
    mainBranchNumber VARCHAR(5)    CONSTRAINT fp_mainbr_fk REFERENCES MAIN_BRANCH(branchNumber)
);

-- TABLE 13: AREA

CREATE TABLE AREA (
    areaID     CHAR(4)      CONSTRAINT area_pk PRIMARY KEY,
    areaName   VARCHAR(30) NOT NULL,
    areaType   VARCHAR(20),
    areaState CHAR(2)       NOT NULL
);

-- TABLE 14: COVERS

CREATE TABLE COVERS (
    areaID      CHAR(4) CONSTRAINT covers_area_fk REFERENCES AREA(areaID) ON DELETE CASCADE,
    employeeID CHAR(9) CONSTRAINT covers_csr_fk REFERENCES CLIENT_SERVICE_REPRESENTATIVE(employeeID) ON DELETE CASCADE,
    CONSTRAINT covers_pk PRIMARY KEY (areaID, employeeID)
);

-- TABLE 15: PRODUCT_GROUP

CREATE TABLE PRODUCT_GROUP (
    groupID      CHAR(3)         CONSTRAINT pgroup_pk PRIMARY KEY,
    groupName    VARCHAR(30)     NOT NULL,
    description VARCHAR(200)
);

-- TABLE 16: SPECIALTY_OF

CREATE TABLE SPECIALTY_OF (
    groupID     CHAR(3) CONSTRAINT spec_group_fk REFERENCES PRODUCT_GROUP(groupID) ON DELETE CASCADE,
    employeeID CHAR(9) CONSTRAINT spec_csr_fk REFERENCES CLIENT_SERVICE_REPRESENTATIVE(employeeID) ON DELETE CASCADE,
    CONSTRAINT spec_pk PRIMARY KEY (groupID, employeeID)
);

-- TABLE 17: COURSE

CREATE TABLE COURSE (
    courseNumber CHAR(4)        CONSTRAINT course_pk PRIMARY KEY,
    name          VARCHAR(25)   NOT NULL,
    description   VARCHAR(200),
    internalCost NUMBER(8,2),
    groupID       CHAR(3)       NOT NULL
                                CONSTRAINT course_group_fk REFERENCES PRODUCT_GROUP(groupID),
    CONSTRAINT course_cost_chk CHECK (internalCost >= 0)
);

-- TABLE 18: ANNUAL_REFRESHER_COURSE

CREATE TABLE ANNUAL_REFRESHER_COURSE (
    courseNumber CHAR(4) CONSTRAINT arc_pk PRIMARY KEY
                           CONSTRAINT arc_course_fk REFERENCES COURSE(courseNumber) ON DELETE CASCADE
);

-- TABLE 19: TRAINING_SESSION

CREATE TABLE TRAINING_SESSION (
    courseNumber CHAR(4)        CONSTRAINT ts_pk PRIMARY KEY
                                CONSTRAINT ts_course_fk REFERENCES COURSE(courseNumber) ON DELETE CASCADE,
    startDate     DATE,
    endDate       DATE,
    location      VARCHAR(30),
    instructorID CHAR(9)        CONSTRAINT ts_instructor_fk REFERENCES EMPLOYEES(employeeID),
    CONSTRAINT ts_dates_chk CHECK (endDate >= startDate)
);

-- TABLE 20: COURSE_COMPLETION

CREATE TABLE COURSE_COMPLETION (
    employeeID      CHAR(9) CONSTRAINT cc_emp_fk REFERENCES EMPLOYEES(employeeID) ON DELETE CASCADE,
    courseNumber    CHAR(4) CONSTRAINT cc_course_fk REFERENCES COURSE(courseNumber) ON DELETE CASCADE,
    completionDate DATE,
    CONSTRAINT cc_pk PRIMARY KEY (employeeID, courseNumber, completionDate)
);

-- TABLE 21: PRODUCT_LINE

CREATE TABLE PRODUCT_LINE (
    lineNo         CHAR(4)       CONSTRAINT pline_pk PRIMARY KEY,
    lineName       VARCHAR(30)   NOT NULL,
    beginDate      DATE,
    notes          VARCHAR(200),
    topProfitItem CHAR(6),
    topVolumeItem CHAR(6),
    groupID        CHAR(3)       NOT NULL
                                 CONSTRAINT pline_group_fk REFERENCES PRODUCT_GROUP(groupID)
);

-- TABLE 22: DIRECTS

CREATE TABLE DIRECTS (
    lineNo      CHAR(4) CONSTRAINT directs_line_fk REFERENCES PRODUCT_LINE(lineNo) ON DELETE CASCADE,
    employeeID CHAR(9) CONSTRAINT directs_plm_fk REFERENCES PRODUCT_LINE_MANAGER(employeeID) ON DELETE CASCADE,
    CONSTRAINT directs_pk PRIMARY KEY (lineNo, employeeID)
);

-- TABLE 23: BRAND

CREATE TABLE BRAND (
    brandID         CHAR(5)      CONSTRAINT brand_pk PRIMARY KEY,
    brandName       VARCHAR(30) NOT NULL,
    brandCategory   VARCHAR(30),
    brandManagerID CHAR(9)       CONSTRAINT brand_bm_fk REFERENCES BRAND_MANAGER(employeeID)
);

-- TABLE 24: PRODUCT

CREATE TABLE PRODUCT (
    productID    CHAR(6)      CONSTRAINT product_pk PRIMARY KEY,
    productName VARCHAR(50) NOT NULL,
    avgUnitCost NUMBER(8,2),
    lineNo       CHAR(4)      NOT NULL
                              CONSTRAINT product_line_fk REFERENCES PRODUCT_LINE(lineNo),
    brandID      CHAR(5)      NOT NULL
                              CONSTRAINT product_brand_fk REFERENCES BRAND(brandID),
    CONSTRAINT product_cost_chk CHECK (avgUnitCost >= 0)
);

-- TABLE 25: STATE

CREATE TABLE STATE (
    stateCode     CHAR(2)      CONSTRAINT state_pk PRIMARY KEY,
    stateName     VARCHAR(30) NOT NULL,
    salesTaxRate NUMBER(4,3),
    CONSTRAINT state_tax_chk CHECK (salesTaxRate >= 0)
);

-- TABLE 26: PRICE

CREATE TABLE PRICE (
    productID      CHAR(6)      CONSTRAINT price_product_fk REFERENCES PRODUCT(productID) ON DELETE CASCADE,
    stateCode      CHAR(2)      CONSTRAINT price_state_fk REFERENCES STATE(stateCode) ON DELETE CASCADE,
    effectiveDate DATE,
    listPrice      NUMBER(6,2),
    CONSTRAINT price_pk PRIMARY KEY (productID, stateCode, effectiveDate),
    CONSTRAINT price_list_chk CHECK (listPrice >= 0)
);

-- TABLE 27: PROMOTION

CREATE TABLE PROMOTION (
    promoID      CHAR(5)       CONSTRAINT promo_pk PRIMARY KEY,
    promoBudget NUMBER(10,2),
    startDate    DATE          NOT NULL,
    endDate      DATE,
    productID    CHAR(6)       CONSTRAINT promo_product_fk REFERENCES PRODUCT(productID),
    employeeID   CHAR(9)       CONSTRAINT promo_bm_fk REFERENCES BRAND_MANAGER(employeeID),
    CONSTRAINT promo_budget_chk CHECK (promoBudget >= 0),
    CONSTRAINT promo_dates_chk CHECK (endDate >= startDate)
);

-- TABLE 28: RUNS_IN

CREATE TABLE RUNS_IN (
    promoID    CHAR(5) CONSTRAINT runsin_promo_fk REFERENCES PROMOTION(promoID) ON DELETE CASCADE,
    stateCode CHAR(2) CONSTRAINT runsin_state_fk REFERENCES STATE(stateCode) ON DELETE CASCADE,
    CONSTRAINT runsin_pk PRIMARY KEY (promoID, stateCode)
);

-- TABLE 29: TEAM

CREATE TABLE TEAM (
    teamID        CHAR(5)      CONSTRAINT team_pk PRIMARY KEY,
    teamName      VARCHAR(30) NOT NULL,
    teamWorkArea VARCHAR(30),
    teamLead      CHAR(9)      NOT NULL
                               CONSTRAINT team_lead_fk REFERENCES CLIENT_SERVICE_REPRESENTATIVE(employeeID)
);

-- TABLE 30: PART_OF

CREATE TABLE PART_OF (
    teamID      CHAR(5) CONSTRAINT partof_team_fk REFERENCES TEAM(teamID) ON DELETE CASCADE,
    employeeID CHAR(9) CONSTRAINT partof_csr_fk REFERENCES CLIENT_SERVICE_REPRESENTATIVE(employeeID) ON DELETE CASCADE,
    CONSTRAINT partof_pk PRIMARY KEY (teamID, employeeID)
);

-- TABLE 31: CLIENT

CREATE TABLE CLIENT (
    clientID               CHAR(6)      CONSTRAINT client_pk PRIMARY KEY,
    organizationName       VARCHAR(50) NOT NULL,
    primaryStreet          VARCHAR(50) NOT NULL,
    primaryCity            VARCHAR(30) NOT NULL,
    primaryState           CHAR(2)      NOT NULL,
    primaryZip             CHAR(5)      NOT NULL,
    primaryContactName     VARCHAR(50),
    primaryContactTitle    VARCHAR(30),
    primaryContactPhone    CHAR(10),
    primaryContactEmail    VARCHAR(50),
    clientType             VARCHAR(20),
    teamID                 CHAR(5)      NOT NULL
                                        CONSTRAINT client_team_fk REFERENCES TEAM(teamID)
);

-- TABLE 32: CLIENT_SITE

CREATE TABLE CLIENT_SITE (
    clientID        CHAR(6)      CONSTRAINT site_client_fk REFERENCES CLIENT(clientID) ON DELETE CASCADE,
    siteID          CHAR(3),
    siteName        VARCHAR(50),
    siteStreet      VARCHAR(50) NOT NULL,
    siteCity        VARCHAR(30) NOT NULL,
    siteState       CHAR(2)      NOT NULL,
    siteZip         CHAR(5)      NOT NULL,
    visitFrequency VARCHAR(15),
    siteSize        VARCHAR(10),
    CONSTRAINT site_pk PRIMARY KEY (clientID, siteID)
);

-- TABLE 33: FEEDBACK

CREATE TABLE FEEDBACK (
    feedbackID    CHAR(6)       CONSTRAINT feedback_pk PRIMARY KEY,
    feedbackText VARCHAR(200),
    feedbackDate DATE           NOT NULL,
    clientID      CHAR(6)       NOT NULL
                                 CONSTRAINT feedback_client_fk REFERENCES CLIENT(clientID),
    employeeID    CHAR(9)       NOT NULL
                                 CONSTRAINT feedback_plm_fk REFERENCES PRODUCT_LINE_MANAGER(employeeID)
);

-- Sequence used to generate Feedback IDs

CREATE SEQUENCE FEEDBACK_SEQ START WITH 1 INCREMENT BY 1 MAXVALUE 99999;

-- Trigger used to automatically generate Feedback IDs
CREATE OR REPLACE TRIGGER FEEDBACK_ID_TRIGGER
BEFORE INSERT
ON FEEDBACK
FOR EACH ROW
BEGIN
    SELECT 'F' || LPAD(FEEDBACK_SEQ.NEXTVAL, 5, '0')
    INTO :NEW.FEEDBACKID
    FROM dual;
END;
/

-- Trigger used to prevent future feedback dates
CREATE OR REPLACE TRIGGER FEEDBACK_DATE_TRIGGER
BEFORE INSERT OR UPDATE OF FEEDBACKDATE
ON FEEDBACK
FOR EACH ROW
BEGIN
    IF :NEW.FEEDBACKDATE > TRUNC(SYSDATE) THEN
        RAISE_APPLICATION_ERROR(
             -20003,
             'Feedback date cannot be in the future.'
        );
    END IF;
END;
/

-- TABLE 34: ABOUT

CREATE TABLE ABOUT (
    feedbackID CHAR(6) CONSTRAINT about_feedback_fk REFERENCES FEEDBACK(feedbackID) ON DELETE CASCADE,
    productID   CHAR(6) CONSTRAINT about_product_fk REFERENCES PRODUCT(productID) ON DELETE CASCADE,
    CONSTRAINT about_pk PRIMARY KEY (feedbackID, productID)
);

-- TABLE 35: ORDERS

CREATE TABLE ORDERS (
    orderID                CHAR(8)      CONSTRAINT orders_pk PRIMARY KEY,
    orderDate              DATE         NOT NULL,
    shippingDate           DATE,
    shippingMethod         VARCHAR(20),
    status                 VARCHAR(11) NOT NULL,
    isRushOrder            CHAR(1)      NOT NULL,
    orderDiscount          NUMBER(6,2),
    expectedDeliveryDate   DATE,
    clientID               CHAR(6)      NOT NULL
                                        CONSTRAINT orders_client_fk REFERENCES CLIENT(clientID),
     teamID                CHAR(5)      NOT NULL
                                        CONSTRAINT orders_team_fk REFERENCES TEAM(teamID),
     CONSTRAINT orders_status_chk   CHECK (status IN ('Fulfilled','Cancelled','Unfulfilled')),
     CONSTRAINT orders_rush_chk     CHECK (isRushOrder IN ('Y','N')),
     CONSTRAINT orders_discount_chk CHECK (orderDiscount >= 0),
     CONSTRAINT orders_ship_chk     CHECK (shippingDate >= orderDate),
     CONSTRAINT orders_expected_chk CHECK (expectedDeliveryDate >= orderDate)
);

-- TABLE 36: ORDER_DETAILS

CREATE TABLE ORDER_DETAILS (
    orderID       CHAR(8)      CONSTRAINT od_order_fk REFERENCES ORDERS(orderID) ON DELETE CASCADE,
    productID     CHAR(6)      CONSTRAINT od_product_fk REFERENCES PRODUCT(productID),
    quantity      NUMBER(6,0) NOT NULL,
    price         NUMBER(8,2) NOT NULL,
    itemDiscount NUMBER(6,2),
    CONSTRAINT od_pk PRIMARY KEY (orderID, productID),
    CONSTRAINT od_quantity_chk CHECK (quantity > 0),
    CONSTRAINT od_price_chk    CHECK (price >= 0),
    CONSTRAINT od_discount_chk CHECK (itemDiscount >= 0)
);

-- TABLE 37: INCIDENT_REPORT

CREATE TABLE INCIDENT_REPORT (
    incidentNumber         CHAR(6)        CONSTRAINT ir_pk PRIMARY KEY,
    incidentDate           DATE           NOT NULL,
    complaintReceivedDate DATE            NOT NULL,
    description            VARCHAR(200)   NOT NULL,
    clientID               CHAR(6)        NOT NULL
                                          CONSTRAINT ir_client_fk REFERENCES CLIENT(clientID),
     teamID                 CHAR(5)       NOT NULL
                                          CONSTRAINT ir_team_fk REFERENCES TEAM(teamID),
     CONSTRAINT ir_dates_chk CHECK (complaintReceivedDate >= incidentDate)
);

-- TABLE 38: INCIDENT_REVIEW

CREATE TABLE INCIDENT_REVIEW (
    regionalManagerID CHAR(9)         NOT NULL
                                      CONSTRAINT irev_rm_fk REFERENCES REGIONAL_MANAGER(employeeID),
    incidentNumber     CHAR(6)       CONSTRAINT irev_ir_fk REFERENCES INCIDENT_REPORT(incidentNumber) ON DELETE CASCADE,
    reviewDate         DATE,
    managerComments    VARCHAR(200),
    actionTaken        VARCHAR(200),
    CONSTRAINT irev_pk PRIMARY KEY (incidentNumber, reviewDate)
);
