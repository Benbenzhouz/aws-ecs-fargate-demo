# Multi-stage build for Spring Boot application
FROM maven:3.9.5-openjdk-17 AS build

WORKDIR /app

# Copy pom.xml and download dependencies (for better caching)
COPY pom.xml .
RUN mvn dependency:go-offline -B

# Copy source code and build application
COPY src ./src
RUN mvn clean package -DskipTests

# Runtime stage with minimal JRE
FROM openjdk:17-jre-slim

WORKDIR /app

# Copy the built jar from build stage
COPY --from=build /app/target/*.jar app.jar

# Set JVM options for minimal memory usage
ENV JAVA_OPTS="-Xms128m -Xmx256m -XX:+UseG1GC -XX:MaxGCPauseMillis=200"

EXPOSE 80

# Run the application
CMD ["sh", "-c", "java $JAVA_OPTS -Dserver.port=80 -jar app.jar"]