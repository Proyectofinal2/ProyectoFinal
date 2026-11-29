# Imagen de la API. Se construye desde la raiz del repo.
FROM mcr.microsoft.com/dotnet/sdk:10.0 AS build
WORKDIR /src
COPY MonteCarlo.API/MonteCarlo.API.csproj MonteCarlo.API/
RUN dotnet restore MonteCarlo.API/MonteCarlo.API.csproj
COPY MonteCarlo.API/ MonteCarlo.API/
RUN dotnet publish MonteCarlo.API/MonteCarlo.API.csproj -c Release -o /app --no-restore

FROM mcr.microsoft.com/dotnet/aspnet:10.0
WORKDIR /app
COPY --from=build /app .
ENTRYPOINT ["dotnet", "MonteCarlo.API.dll"]
