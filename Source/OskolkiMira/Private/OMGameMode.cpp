#include "OMGameMode.h"
#include "OMCameraPawn.h"
#include "OMPlayerController.h"
#include "OMWorldGenerator.h"
#include "Engine/World.h"

AOMGameMode::AOMGameMode()
{
    DefaultPawnClass = AOMCameraPawn::StaticClass();
    PlayerControllerClass = AOMPlayerController::StaticClass();
}

void AOMGameMode::BeginPlay()
{
    Super::BeginPlay();
    if (GetWorld())
    {
        GetWorld()->SpawnActor<AOMWorldGenerator>(AOMWorldGenerator::StaticClass(), FVector::ZeroVector, FRotator::ZeroRotator);
    }
}
