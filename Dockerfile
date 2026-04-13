FROM mcr.microsoft.com/powershell:alpine-3.17
WORKDIR /app
COPY watchdog.ps1 .
CMD [ "pwsh", "-File", "./watchdog.ps1" ]
