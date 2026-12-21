FROM scratch
WORKDIR /app
COPY backend/swucpc-api /app/api
COPY index.html /app/index.html
COPY httplib-LICENSE /app/httplib-LICENSE
USER 10001:10001
EXPOSE 8080
HEALTHCHECK --interval=5s --timeout=3s --retries=5 CMD ["/app/api","--healthcheck"]
ENTRYPOINT ["/app/api","--container"]
