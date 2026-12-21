default:
    @just --list

run *args:
    dotnet run -- {{args}}

build:
    dotnet build -c Release

publish:
    dotnet publish -c Release -o dist

check:
    dotnet build --no-incremental
