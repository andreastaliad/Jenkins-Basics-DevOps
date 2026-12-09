FROM eclipse-temurin:21-jre
WORKDIR /app
COPY target/demo-0.0.1-SNAPSHOT.jar ./app.jar
EXPOSE 8082
CMD ["java", "-jar", "target/demo-0.0.1-SNAPSHOT.jar", "--server.port=8082"]
