

CREATE TABLE BookCopies (
    CopyId INT PRIMARY KEY IDENTITY(1,1),
    BookId INT NOT NULL,
    IsAvailable BIT NOT NULL DEFAULT 1,   -- 1 = available, 0 = rented out
    CONSTRAINT FK_BookCopies_Books FOREIGN KEY (BookId)
        REFERENCES Books(B_Id)
        ON UPDATE CASCADE
        ON DELETE CASCADE
);
INSERT INTO BookCopies (BookId, IsAvailable) VALUES
(1000, 1),
(1000, 1),
(1001, 1),
(1002, 1),
(1002, 1),
(1003, 1);
GO;


CREATE PROCEDURE dbo.CheckoutBook
    @MemberId INT,
    @CopyId   INT
AS
BEGIN
    SET NOCOUNT ON;

   
    IF NOT EXISTS (
        SELECT 1
        FROM BookCopies
        WHERE CopyId = @CopyId
          AND IsAvailable = 1
    )
    BEGIN
        RAISERROR('This copy is not available for checkout.', 16, 1);
        RETURN;
    END;

   
    INSERT INTO Borrowing (UserId, CopyId, BorrowDate, ReturnDate)
    VALUES (@MemberId, @CopyId, GETDATE(), NULL);

   
    UPDATE BookCopies
    SET IsAvailable = 0
    WHERE CopyId = @CopyId;
END;
GO;


CREATE PROCEDURE dbo.ReturnBook
    @MemberId INT,
    @CopyId   INT
AS
BEGIN
    SET NOCOUNT ON;

    UPDATE br
    SET ReturnDate = GETDATE()
    FROM Borrowing br
    WHERE br.UserId   = @MemberId
      AND br.CopyId   = @CopyId
      AND br.ReturnDate IS NULL;

    IF @@ROWCOUNT = 0
    BEGIN
        RAISERROR('No active borrowing found for this member and copy.', 16, 1);
        RETURN;
    END;

    
    UPDATE BookCopies
    SET IsAvailable = 1
    WHERE CopyId = @CopyId;
END;
GO


CREATE FUNCTION dbo.GetBookCountByAuthor (@AuthorId INT)
RETURNS INT
AS
BEGIN
    DECLARE @BookCount INT;

    SELECT @BookCount = COUNT(*)
    FROM Books
    WHERE AuthorId = @AuthorId;

    RETURN @BookCount;
END;
GO
select * from Author;


CREATE FUNCTION dbo.GetOverdueBorrowings()
RETURNS TABLE
AS
RETURN
(
    SELECT 
        br.BorrowId,
        br.UserId,
        u.UserName,
        br.CopyId,
        bc.BookId,
        b.Title,
        br.BorrowDate,
        br.ReturnDate
    FROM Borrowing  br
    JOIN Users      u  ON br.UserId = u.UserId
    JOIN BookCopies bc ON br.CopyId = bc.CopyId
    JOIN Books      b  ON bc.BookId = b.BookId
    WHERE br.ReturnDate IS NULL
      AND br.BorrowDate < DATEADD(DAY, -7, CAST(GETDATE() AS DATE))
);
GO

EXEC dbo.CheckoutBook @MemberId = 1, @CopyId = 101;
EXEC dbo.ReturnBook @MemberId = 1, @CopyId = 101;
SELECT dbo.GetBookCountByAuthor(2001) AS NoOfBooks;
SELECT * FROM dbo.GetOverdueBorrowings();
