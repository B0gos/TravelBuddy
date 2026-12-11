FROM node:latest

WORKDIR /root/

ADD package.json ./
RUN ["npm", "install"]

ADD server.js ./
ADD modules/ ./modules/

EXPOSE 3000/tcp
ENTRYPOINT ["node", "server.js"]
