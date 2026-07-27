#  Stage 1: Build the React application 

# Use Node.js 20 only for installing dependencies
# and creating the optimized React production build.
FROM node:20-alpine AS build

# Set the working directory for the build stage.
WORKDIR /app

# Copy dependency files first to improve Docker layer caching.
COPY package*.json ./

# Install dependencies exactly as recorded in package-lock.json.
RUN npm ci

# Copy the frontend source code into the build container.
COPY . .

# Build the optimized Vite/React production files.
# Vite creates the output inside /app/dist.
RUN npm run build


# Stage 2: Serve the application with Nginx 

# Start a clean and lightweight Nginx runtime image.
# Node.js is no longer required after React has been compiled.
FROM nginx:alpine

# Copy only the compiled production files from Stage 1.
COPY --from=build /app/dist /usr/share/nginx/html

# Use our Nginx configuration for React routing and API proxying.
COPY nginx.conf /etc/nginx/conf.d/default.conf

# Nginx serves HTTP traffic on port 80.
EXPOSE 80

# Run Nginx in the foreground so the Docker container remains active.
CMD ["nginx", "-g", "daemon off;"]