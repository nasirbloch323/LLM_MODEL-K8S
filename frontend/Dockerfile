# Build stage
FROM node:18-alpine AS builder

WORKDIR /app
COPY package.json ./
RUN npm install

COPY src/ ./src/
COPY public/ ./public/
RUN npm run build

# Production stage
FROM nginx:alpine

COPY --from=builder /app/build /usr/share/nginx/html

# Custom nginx config for React Router
RUN echo 'server {     listen 80;     location / {         root /usr/share/nginx/html;         index index.html;         try_files $uri $uri/ /index.html;     }     location /api {         proxy_pass http://backend:8000;     } }' > /etc/nginx/conf.d/default.conf

EXPOSE 80

CMD ["nginx", "-g", "daemon off;"]
