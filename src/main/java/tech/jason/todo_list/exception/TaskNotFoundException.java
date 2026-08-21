package tech.jason.todo_list.exception;

public class TaskNotFoundException extends RuntimeException{

    public TaskNotFoundException(Long id) {
        super("Tâche non trouvée avec l'ID : " + id);
    }

}
