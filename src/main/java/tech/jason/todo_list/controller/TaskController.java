package tech.jason.todo_list.controller;

import lombok.RequiredArgsConstructor;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.*;
import tech.jason.todo_list.dto.TaskRequestDTO;
import tech.jason.todo_list.dto.TaskResponseDTO;
import tech.jason.todo_list.entity.Task;
import tech.jason.todo_list.service.TaskServiceImpl;

import java.util.List;
import java.util.Optional;

@RestController
@RequiredArgsConstructor
@RequestMapping("api/v1/tasks")
public class TaskController {

    private final TaskServiceImpl taskService;

    @GetMapping
    public ResponseEntity<List<TaskResponseDTO>> getAllTasks() {
        return ResponseEntity.ok(taskService.getAllTasks());
    }

    @GetMapping("/{id}")
    public ResponseEntity<Optional<Task>> getTaskById(
            @PathVariable Long id
    ){
        return ResponseEntity.ok(taskService.findTaskById(id));
    }

    @PostMapping
    public ResponseEntity<TaskResponseDTO> createTask(
            @RequestBody Task task
    ){
        taskService.createTask(task);
        return ResponseEntity.status(HttpStatus.CREATED).build();
    }

    @PutMapping("/{id}")
    public ResponseEntity<TaskResponseDTO> UpdateTask(
            @PathVariable Long id,
            @RequestBody TaskRequestDTO task
    ){
        TaskResponseDTO updateTask = taskService.updateTask(id, task);
        return ResponseEntity.status(HttpStatus.OK).build();
    }

    @DeleteMapping("/{id}")
    public void deleteTask(
            @PathVariable Long id
    ){
        taskService.deleteTaskById(id);
    }

}
