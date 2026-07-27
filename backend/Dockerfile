# Use Node.js 20 on Alpine Linux to keep the backend image lightweight.
FROM node:20-alpine

# Set the working directory inside the container.
WORKDIR /app

# Copy dependency files first so Docker can reuse the dependency layer
# when the application source code changes.
COPY package*.json ./

# Install only production dependencies using package-lock.json
# to create a reproducible production build.
RUN npm ci --omit=dev

# Copy the backend source code and assign ownership to the
# built-in non-root Node.js user.
COPY --chown=node:node . .

# Run the application as a non-root user for better container security.
USER node

# The Express backend listens on port 8000.
EXPOSE 8000

# Start the backend application when the container starts.
CMD ["npm", "start"]