#include "runtime/engine/engine.h"
#include "runtime/conversation/conversation.h"
#include <iostream>

using litert::lm::Backend;
using litert::lm::Conversation;
using litert::lm::ConversationConfig;
using litert::lm::Engine;
using litert::lm::EngineSettings;
using litert::lm::JsonMessage;
using litert::lm::Message;
using litert::lm::ModelAssets;

/*

  litert-lm run --from-huggingface-repo=litert-community/gemma-3n-E2B-it-litert-lm \
  gemma-3n-E2B-it-int4 --prompt="..."

*/

int main(int argc, char** argv) {
  const std::string model_path = argv[1];   // e.g. gemma-3n-E2B-it-int4.litertlm
  const std::string image_path = argv[2];   // frame grabbed from the camera

  auto model_assets = ModelAssets::Create(model_path);
  CHECK_OK(model_assets);

  // Vision backend must be declared at engine creation, or image parts are rejected.
  // On a Pi, CPU for both — the VideoCore GPU backend isn't a win here.
  auto engine_settings = EngineSettings::CreateDefault(
      *model_assets,
      /*backend=*/Backend::CPU,
      /*vision_backend=*/Backend::CPU);
  CHECK_OK(engine_settings);

  // Heavyweight: holds the weights. Create once, keep alive for the process lifetime.
  auto engine = Engine::CreateEngine(*engine_settings);
  CHECK_OK(engine);

  auto conversation_config = ConversationConfig::CreateDefault(**engine);
  CHECK_OK(conversation_config);
  auto conversation = Conversation::Create(**engine, *conversation_config);
  CHECK_OK(conversation);

  absl::StatusOr<Message> reply = (*conversation)->SendMessage(JsonMessage{
      {"role", "user"},
      {"content", {
          {{"type", "text"},
           {"text", "List every object you can see. Reply as a JSON array of "
                    "strings and nothing else."}},
          {{"type", "image"}, {"path", image_path}}
      }}});
  CHECK_OK(reply);

  std::cout << *reply << std::endl;
}

/*
// constrained decoding for JSON
LlGuidanceConstraintArg constraint_arg;
constraint_arg.constraint_type = LlgConstraintType::kRegex;
constraint_arg.constraint_string = R"(\[("[a-z ]+",?)*\])";

auto reply = (*conversation)->SendMessage(
    user_message, 
    {
        .decoding_constraint = constraint_arg
    });
*/
