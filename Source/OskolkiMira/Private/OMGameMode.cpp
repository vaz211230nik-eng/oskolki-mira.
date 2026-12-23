#include "OMGameMode.h"
#include "OMCameraPawn.h"
#include "OMPlayerController.h"

AOMGameMode::AOMGameMode()
{
    DefaultPawnClass = AOMCameraPawn::StaticClass();
    PlayerControllerClass = AOMPlayerController::StaticClass();
}