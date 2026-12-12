LITERT_ASSIGN_OR_RETURN(auto env, Environment::Create({}));
LITERT_ASSIGN_OR_RETURN(auto compiled_model,
    CompiledModel::Create(env, "model.tflite", kLiteRtHwAcceleratorCpu));
LITERT_ASSIGN_OR_RETURN(auto input_buffers,  compiled_model.CreateInputBuffers());
LITERT_ASSIGN_OR_RETURN(auto output_buffers, compiled_model.CreateOutputBuffers());

input_buffers[0].Write<float>(absl::MakeConstSpan(input_data, input_size));
compiled_model.Run(input_buffers, output_buffers);
