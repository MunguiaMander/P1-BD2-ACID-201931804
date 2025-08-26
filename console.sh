## Montar la bd en docker
sudo docker run -d \
  --name pg-bd2 \
  -e POSTGRES_USER=postgres \
  -e POSTGRES_PASSWORD=password \
  -p 5432:5432 \
  postgres:16

## Verificar que exista la bd
sudo docker ps

## Endender o apagar el contenedor.
sudo docker stop pg-bd2-201931804
sudo docker start pg-bd2-201931804

## Conectarse al contenedor.
sudo docker exec -it pg-bd2-201931804 psql -U postgres

## Conectarse directo a la db
sudo docker exec -it pg-bd2-201931804 psql -U postgres -d Practica1_BD2_201931804

sudo docker exec -it pg-bd2-201931804 psql -U p1bd2 -d Practica1_BD2_201931804

## Para benchmarks de psql
sudo apt-get update -y
sudo apt-get install -y pgbench
pgbench --version

## Preparando el Script donde Ana le transfiere a Ben
printf 'SELECT transfer(1,2,10);\n' > ~/transfer.sql
ls -l ~/transfer.sql

## Correr el script de pgbench
pgbench -f "$HOME/transfer.sql" -j 10 -c 10 -t 1 -n -r \
  "postgresql://p1bd2:password@127.0.0.1:5432/Practica1_BD2_201931804"

## Para el benchmark de deadlocks 
printf 'SELECT transfer(1,2,1);\n' > t12.sql
printf 'SELECT transfer(2,1,1);\n' > t21.sql

pgbench -f t12.sql -j 5 -c 5 -T 5 -n "postgresql://p1bd2:password@127.0.0.1:5432/Practica1_BD2_201931804" &
pgbench -f t21.sql -j 5 -c 5 -T 5 -n "postgresql://p1bd2:password@127.0.0.1:5432/Practica1_BD2_201931804"