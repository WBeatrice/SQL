-- 1
SELECT EmployeeID, FullName, HireDate
FROM Employees
WHERE HireDate > '2023-01-01'
ORDER BY HireDate ASC;

-- 2
SELECT ProductID, Name, Price, ROUND(Price * 1.2, 3) AS PriceWithTax
FROM Products
WHERE Active = 1;

-- 3
SELECT e.EmployeeID, e.FullName, d.Name AS Department
FROM Employees e
INNER JOIN Departments d ON e.DepartmentID = d.DepartmentID
ORDER BY d.Name, e.FullName;

-- 4
SELECT e.EmployeeID, e.FullName, SUM(oi.Quantity * oi.UnitPrice) AS TotalSales
FROM Employees e
INNER JOIN Orders o ON e.EmployeeID = o.EmployeeID
INNER JOIN OrderItems oi ON o.OrderID = oi.OrderID
GROUP BY e.EmployeeID, e.FullName
ORDER BY TotalSales DESC;

-- 5
SELECT Category, AVG(Price) AS AvgPrice
FROM Products
WHERE Active = 1
GROUP BY Category
HAVING AVG(Price) > 100;

-- 6
WITH RankedProducts AS (
    SELECT ProductID, Name, Category, Price,
           ROW_NUMBER() OVER (PARTITION BY Category ORDER BY Price DESC) AS rn
    FROM Products
    WHERE Active = 1
)
SELECT ProductID, Name, Category, Price, rn
FROM RankedProducts
WHERE rn <= 3
ORDER BY Category, rn;

-- 7
WITH DeptHierarchy AS (
    SELECT 
        DepartmentID,
        Name,
        CAST(Name AS VARCHAR(MAX)) AS Path
    FROM Departments
    WHERE ParentDepartmentID IS NULL AND DepartmentID = 1

    UNION ALL

    SELECT 
        d.DepartmentID,
        d.Name,
        CAST(h.Path + ' > ' + d.Name AS VARCHAR(MAX)) AS Path
    FROM Departments d
    INNER JOIN DeptHierarchy h ON d.ParentDepartmentID = h.DepartmentID
)
SELECT DepartmentID, Name, Path
FROM DeptHierarchy
WHERE DepartmentID IN (1,2,3,4,5,6)
ORDER BY DepartmentID;


-- 8
WITH MonthlySales AS (
    SELECT 
        FORMAT(o.OrderDate, 'yyyy-MM') AS YearMonth,
        SUM(oi.Quantity * oi.UnitPrice) AS TotalSales
    FROM Orders o
    INNER JOIN OrderItems oi ON o.OrderID = oi.OrderID
    WHERE YEAR(o.OrderDate) = 2025
    GROUP BY FORMAT(o.OrderDate, 'yyyy-MM')
)
SELECT *
FROM MonthlySales
PIVOT (
    SUM(TotalSales) FOR YearMonth IN ([2025-07],[2025-08],[2025-09],[2025-10],[2025-11],[2025-12])
) AS PivotTable;

-- 9
SELECT 
    p.ProductID,
    p.Name,
    oi.LastUnitPrice,
    oi.LastOrderDate
FROM Products p
OUTER APPLY (
    SELECT TOP 1 
        oi.UnitPrice AS LastUnitPrice,
        o.OrderDate AS LastOrderDate
    FROM OrderItems oi
    INNER JOIN Orders o ON oi.OrderID = o.OrderID
    WHERE oi.ProductID = p.ProductID
    ORDER BY o.OrderDate DESC
) oi
ORDER BY p.Name;

-- 10
-- /1
DECLARE @payload NVARCHAR(MAX) = N'
[
  {"ProductID": 1, "NewPrice": 149.99},
  {"ProductID": 3, "NewPrice": 89.00},
  {"ProductID": 7, "NewPrice": 19.50}
]';

UPDATE p
SET p.Price = j.NewPrice
FROM Products p
INNER JOIN OPENJSON(@payload)
WITH (
    ProductID INT '$.ProductID',
    NewPrice DECIMAL(12,2) '$.NewPrice'
) j
ON p.ProductID = j.ProductID;

-- /2

DROP TABLE IF EXISTS #EmployeesStage;

CREATE TABLE #EmployeesStage (
    EmployeeID INT,
    FullName NVARCHAR(200),
    DepartmentID INT,
    HireDate DATE,
    Salary DECIMAL(12,2)
);

INSERT INTO #EmployeesStage (EmployeeID, FullName, DepartmentID, HireDate, Salary)
VALUES
(1, N'Иванов Иван', 10, '2023-01-01', 2000.00),
(2, N'Петрова Анна', 20, '2024-02-15', 2500.00),
(3, N'Сидоров Алексей', 30, '2025-03-10', 2200.00);

MERGE Employees AS target
USING #EmployeesStage AS source
ON target.EmployeeID = source.EmployeeID

WHEN MATCHED THEN
    UPDATE SET 
        target.FullName = source.FullName,
        target.DepartmentID = source.DepartmentID,
        target.HireDate = source.HireDate,
        target.Salary = source.Salary,
        target.Active = 1

WHEN NOT MATCHED BY TARGET THEN
    INSERT (EmployeeID, FullName, DepartmentID, HireDate, Salary, Active)
    VALUES (source.EmployeeID, source.FullName, source.DepartmentID, source.HireDate, source.Salary, 1)

WHEN NOT MATCHED BY SOURCE THEN
    UPDATE SET target.Active = 0;
