CREATE DATABASE PROJECT;
GO
USE PROJECT;
GO

-- Accounts Table
CREATE TABLE Accounts (
    AccountID INT IDENTITY(1,1) PRIMARY KEY,
    AccountName NVARCHAR(50) UNIQUE NOT NULL,
    StartDate DATE NOT NULL DEFAULT GETDATE(),
    DaysPaid INT CHECK(DaysPaid >= 0) DEFAULT 30,
    IsBlocked BIT DEFAULT 0
);

-- Characters Table
CREATE TABLE Characters (
    CharacterID INT IDENTITY(1,1) PRIMARY KEY,
    AccountID INT NOT NULL,
    CharacterName NVARCHAR(50) NOT NULL,
    Team NVARCHAR(50),
    SkillLevel INT CHECK(SkillLevel >= 0) DEFAULT 1,
    CONSTRAINT FK_Characters_Accounts FOREIGN KEY (AccountID)
        REFERENCES Accounts(AccountID)
);

-- Items Table
CREATE TABLE Items (
    ItemID INT IDENTITY(1,1) PRIMARY KEY,
    ItemName NVARCHAR(50) NOT NULL,
    ItemType NVARCHAR(50) NOT NULL
);

-- Inventory Table
CREATE TABLE Inventory (
    InventoryID INT IDENTITY(1,1) PRIMARY KEY,
    CharacterID INT NOT NULL,
    ItemID INT NOT NULL,
    Quantity INT CHECK(Quantity > 0),
    SlotNumber INT CHECK(SlotNumber BETWEEN 1 AND 8),
    CONSTRAINT FK_Inventory_Characters FOREIGN KEY (CharacterID)
        REFERENCES Characters(CharacterID),
    CONSTRAINT FK_Inventory_Items FOREIGN KEY (ItemID)
        REFERENCES Items(ItemID)
);

-- Error Log Table
CREATE TABLE Error_Log (
    ErrorID INT IDENTITY(1,1) PRIMARY KEY,
    ErrorType NVARCHAR(50) NOT NULL,
    ErrorDescription NVARCHAR(255),
    ErrorDate DATETIME DEFAULT GETDATE()
);
GO

-- Accounts
INSERT INTO Accounts (AccountName, DaysPaid)
VALUES ('PlayerOne', 30), ('GamerX', 0), ('NoobMaster', 15);

-- Characters
INSERT INTO Characters (AccountID, CharacterName, Team, SkillLevel)
VALUES 
(1, 'KnightRider', 'Red', 50),
(1, 'MageLord', 'Red', 70),
(2, 'ShadowNinja', 'Blue', 90),
(3, 'Healer', 'Green', 60);

-- Items
INSERT INTO Items (ItemName, ItemType)
VALUES ('Sword', 'Weapon'), ('Potion', 'Consumable'), ('Shield', 'Armor');

-- Inventory
INSERT INTO Inventory (CharacterID, ItemID, Quantity, SlotNumber)
VALUES 
(1, 1, 1, 1),
(1, 2, 5, 2),
(2, 2, 10, 1),
(3, 3, 1, 1),
(4, 2, 3, 1);
GO

-- Blocked accounts
CREATE VIEW vwBlockedAccounts AS
SELECT AccountID, AccountName, DaysPaid, IsBlocked
FROM Accounts
WHERE IsBlocked = 1;
GO

-- Top 20 characters by skill
CREATE VIEW vwTopSkill AS
SELECT TOP 20 c.CharacterID, c.CharacterName, c.SkillLevel, a.AccountName
FROM Characters c
JOIN Accounts a ON c.AccountID = a.AccountID
ORDER BY c.SkillLevel DESC;
GO

-- Top 20 stacked items
CREATE VIEW vwTopStackedItems AS
SELECT TOP 20 i.ItemName, inv.CharacterID, inv.Quantity
FROM Inventory inv
JOIN Items i ON inv.ItemID = i.ItemID
ORDER BY inv.Quantity DESC;
GO

-- 5 most popular items (number of characters having the item)
CREATE VIEW vwPopItems AS
SELECT TOP 5 i.ItemName, COUNT(DISTINCT inv.CharacterID) AS NumCharacters
FROM Inventory inv
JOIN Items i ON inv.ItemID = i.ItemID
GROUP BY i.ItemName
ORDER BY NumCharacters DESC;
GO

-- Register Account
CREATE PROCEDURE spRegister
    @AccountName NVARCHAR(50),
    @DaysPaid INT
AS
BEGIN
    IF EXISTS (SELECT 1 FROM Accounts WHERE AccountName = @AccountName)
    BEGIN
        PRINT 'Account name already exists!';
        RETURN;
    END
    INSERT INTO Accounts (AccountName, DaysPaid)
    VALUES (@AccountName, @DaysPaid);
END;
GO

-- Add Time to Account
CREATE PROCEDURE spAddTime
    @AccountName NVARCHAR(50),
    @Days INT
AS
BEGIN
    IF NOT EXISTS (SELECT 1 FROM Accounts WHERE AccountName = @AccountName)
    BEGIN
        PRINT 'Account does not exist!';
        RETURN;
    END
    UPDATE Accounts
    SET DaysPaid = DaysPaid + @Days
    WHERE AccountName = @AccountName;
END;
GO

-- Add Item to Inventory
CREATE PROCEDURE spAddItem
    @CharacterID INT,
    @ItemID INT,
    @Quantity INT
AS
BEGIN
    DECLARE @Count INT;
    SELECT @Count = COUNT(*) FROM Inventory WHERE CharacterID = @CharacterID;
    IF @Count >= 8
    BEGIN
        PRINT 'No free inventory slot!';
        RETURN;
    END
    INSERT INTO Inventory (CharacterID, ItemID, Quantity, SlotNumber)
    VALUES (@CharacterID, @ItemID, @Quantity, @Count + 1);
END;
GO

-- Add Character
CREATE PROCEDURE spAddChar
    @AccountID INT,
    @CharacterName NVARCHAR(50),
    @Team NVARCHAR(50),
    @SkillLevel INT
AS
BEGIN
    INSERT INTO Characters (AccountID, CharacterName, Team, SkillLevel)
    VALUES (@AccountID, @CharacterName, @Team, @SkillLevel);
END;
GO

-- Send Letter (account status)
CREATE PROCEDURE spSendLetter
    @IncludeNews BIT = 0
AS
BEGIN
    SELECT AccountName, DaysPaid, IsBlocked
    FROM Accounts;

    IF @IncludeNews = 1
    BEGIN
        PRINT 'Latest News: New dungeon added this week!';
    END
END;
GO

-- Trigger to check if account should be blocked
CREATE TRIGGER trgBlockAccount
ON Accounts
AFTER UPDATE
AS
BEGIN
    UPDATE Accounts
    SET IsBlocked = CASE WHEN DaysPaid <= 0 THEN 1 ELSE 0 END
    WHERE AccountID IN (SELECT AccountID FROM inserted);
END;
GO

-- Trigger to log inventory changes
CREATE TRIGGER trgInventoryLog
ON Inventory
AFTER INSERT, UPDATE
AS
BEGIN
    INSERT INTO Error_Log (ErrorType, ErrorDescription)
    VALUES ('InventoryChange', 'Inventory updated for a character');
END;
GO

CREATE INDEX idxAccountName ON Accounts(AccountName);
CREATE INDEX idxCharacterName ON Characters(CharacterName);
CREATE INDEX idxItemName ON Items(ItemName);
CREATE INDEX idxInventoryCharacter ON Inventory(CharacterID);

