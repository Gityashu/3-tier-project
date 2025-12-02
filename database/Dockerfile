FROM postgres:15-alpine
COPY init.sql /docker-entrypoint-initdb.d/
ENV POSTGRES_DB=users_db
ENV POSTGRES_USER=postgres
ENV POSTGRES_PASSWORD=SecurePass123!
EXPOSE 5432