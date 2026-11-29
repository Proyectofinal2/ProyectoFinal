# Imagen de la WEB. Se construye desde la raiz del repo.
FROM mcr.microsoft.com/dotnet/sdk:10.0 AS build
WORKDIR /src
COPY MonteCarlo.WEB/MonteCarlo.WEB.csproj MonteCarlo.WEB/
RUN dotnet restore MonteCarlo.WEB/MonteCarlo.WEB.csproj
COPY MonteCarlo.WEB/ MonteCarlo.WEB/
RUN dotnet publish MonteCarlo.WEB/MonteCarlo.WEB.csproj -c Release -o /app --no-restore

FROM mcr.microsoft.com/dotnet/aspnet:10.0
WORKDIR /app
COPY --from=build /app .
ENTRYPOINT ["dotnet", "MonteCarlo.WEB.dll"]
