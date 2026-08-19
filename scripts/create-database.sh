====================== Connect to RDS and create DB =========================

--> Connect to RDS mysql to create required database and users

mysql -h mysqlwp.cdbmlufgqkjd.ap-south-1.rds.amazonaws.com -P 3306 -u admin -p

--> Create a database 

CREATE DATABASE wordpress;
CREATE USER 'wpuser' IDENTIFIED BY 'root123456';
GRANT ALL PRIVILEGES ON wordpress.* TO wpuser;
FLUSH PRIVILEGES;
Exit