package tech.jason.todo_list.dto;

import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Size;
import tech.jason.todo_list.entity.TaskPriority;
import tech.jason.todo_list.entity.TaskStatus;

import java.time.LocalDate;

public record TaskRequestDTO(
        @NotBlank(message = "Le titre est obligatoire")
        @Size(max = 255, message = "Le titre ne doit pas dépasser 255 caractères")
        String title,

        String description,

        @NotNull(message = "Le statut est obligatoire")
        TaskStatus status,

        TaskPriority priority,

        LocalDate dueDate
) {
}
