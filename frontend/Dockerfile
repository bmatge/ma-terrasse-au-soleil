FROM node:20-alpine AS dev
WORKDIR /app
COPY package.json package-lock.json* ./
RUN npm install
COPY . .
CMD ["npm", "run", "dev", "--", "--host", "0.0.0.0"]

FROM dev AS build
RUN npm run build

FROM nginx:alpine AS production
COPY --from=build /app/dist /usr/share/nginx/html
COPY nginx.conf /etc/nginx/conf.d/default.conf
# Dossier du journal d'accès, inscriptible par les processus de nginx (voir nginx.conf).
RUN mkdir -p /var/log/ausoleil && chown nginx:nginx /var/log/ausoleil
